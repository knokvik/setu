import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';
import 'package:setu_backend/src/repo/in_memory_repository.dart';
import 'package:setu_backend/src/repo/sync_repository.dart';
import 'package:setu_backend/src/security/jwt.dart';
import 'package:setu_backend/src/security/password_hasher.dart';
import 'package:setu_backend/src/server.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const _secret = 'test-secret-not-for-production';
final _now = DateTime.utc(2026, 8, 21, 10, 44);

Future<RuleSet> _loadRuleSet() async {
  final file = File('${Directory.current.path}/../rules/imci-mvp-1.0.0.json');
  return RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
}

/// A §7.1 document whose fields make the engine produce RED via RESP-02.
Map<String, dynamic> _assessmentPayload({
  String id = 'assessment-1',
  int ageMonths = 24,
  DateTime? createdAtDevice,
  String schemaVersion = '1.0.0',
}) => {
  'schema_version': schemaVersion,
  'assessment_id': id,
  'patient_id': 'patient-1',
  'worker_id': 'worker-1',
  'device_id': 'device-1',
  'created_at_device': (createdAtDevice ?? _now).toIso8601String(),
  'encounter_type': 'INITIAL',
  'consent_obtained': true,
  'patient': {'age_months': ageMonths, 'sex': 'M'},
  // Complete: every field the ruleset's RED rules need, so the server's re-run
  // can reach a band rather than NEEDS_MORE_INFO.
  'symptoms': {
    'cough': {'value': 'YES', 'source': 'GUIDED_ANSWER'},
    'fever': {'value': 'NO', 'source': 'GUIDED_ANSWER'},
    'diarrhoea': {'value': 'NO', 'source': 'GUIDED_ANSWER'},
  },
  'vitals': {
    'respiratory_rate': {'value': 58, 'source': 'MEASURED'},
    'temperature_c': {'value': 36.8, 'source': 'MEASURED'},
    'muac_mm': {'value': 140, 'source': 'MEASURED'},
  },
  'danger_signs': {
    for (final sign in const [
      'unable_to_drink_or_breastfeed',
      'vomits_everything',
      'convulsions_this_illness',
      'convulsing_now',
      'lethargic_or_unconscious',
    ])
      sign: {'value': 'NO', 'source': 'GUIDED_ANSWER'},
  },
  'observations': {
    for (final observation in const [
      'chest_indrawing',
      'stridor_when_calm',
      'grunting',
      'nasal_flaring',
      'severe_respiratory_distress',
      'lethargic_or_unconscious',
      'sunken_eyes',
      'stiff_neck',
      'oedema_both_feet',
      'visible_severe_wasting',
    ])
      observation: {'value': 'NO', 'source': 'GUIDED_ANSWER'},
    'skin_pinch': {'value': 'NORMAL', 'source': 'CONFIRMED_BY_WORKER'},
    'drinking_pattern': {'value': 'NORMAL', 'source': 'CONFIRMED_BY_WORKER'},
  },
  'capture': {'input_mode': 'MANUAL', 'language': 'hi-IN'},
  'worker_override': {'escalate_to_red': false},
  'versions': {
    'app': '0.4.1',
    'schema': '1.0.0',
    'ruleset': 'imci-mvp-1.0.0',
    'engine': '1.0.0',
    'extractor': 'none',
    'asr_model': 'none',
  },
};

Map<String, dynamic> _triage({String band = 'RED', String ruleset = 'imci-mvp-1.0.0'}) => {
  'band': band,
  'fired_rules': [
    {
      'rule_id': 'RESP-02',
      'severity': 'RED',
      'category': 'COUGH_BREATHING',
      'reason_key': 'reason.fast_breathing',
      'reason_text': 'Fast breathing for age: 58/min.',
      'evidence': {'vitals.respiratory_rate': 58},
    },
  ],
  'blocking_questions': <String>[],
  'floored_by': <String>[],
  'escalated_by_worker': false,
  'advice_key': 'advice.red.urgent_referral',
  'ruleset_version': ruleset,
  'engine_version': '1.0.0',
};

void main() {
  late InMemorySyncRepository repository;
  late RuleSet ruleset;
  late Handler handler;
  late JwtCodec jwt;
  late String token;

  const hasher = PasswordHasher(iterations: 1, memoryPowerOf2: 12, lanes: 1);

  setUpAll(() async => ruleset = await _loadRuleSet());

  setUp(() {
    repository = InMemorySyncRepository()
      ..seedWorker(WorkerAccount(
        id: 'worker-1',
        code: 'W-114',
        name: 'Sunita D.',
        role: WorkerRole.asha,
        passwordHash: hasher.hash('correct horse battery'),
        phcId: 'phc-1',
      ));

    jwt = const JwtCodec(_secret);
    handler = SetuServer(
      repository: repository,
      ruleset: ruleset,
      jwt: jwt,
      clock: () => _now,
    ).handler;

    token = jwt.issue(JwtClaims(
      subject: 'worker-1',
      role: WorkerRole.asha,
      deviceId: 'device-1',
      issuedAt: _now,
      expiresAt: _now.add(const Duration(minutes: 15)),
    ));
  });

  Future<Response> post(String path, Object body, {String? bearer}) async => handler(
    Request(
      'POST',
      Uri.parse('http://localhost$path'),
      body: jsonEncode(body),
      headers: {
        'content-type': 'application/json',
        if (bearer != null) 'authorization': 'Bearer $bearer',
      },
    ),
  );

  Future<Map<String, dynamic>> jsonOf(Response response) async =>
      (jsonDecode(await response.readAsString()) as Map).cast<String, dynamic>();

  Future<Response> sendBatch(List<Object> items, {String? bearer}) =>
      post('/api/v1/sync/batch', {'device_id': 'device-1', 'items': items}, bearer: bearer ?? token);

  Object assessmentItem({String id = 'assessment-1', Map<String, dynamic>? payload, Map<String, dynamic>? triage}) => {
    'type': 'ASSESSMENT',
    'id': id,
    'payload': payload ?? _assessmentPayload(id: id),
    'triage': triage ?? _triage(),
    'referral_text': 'REFER NOW to the PHC.',
  };

  group('§13.2 Argon2id password hashing', () {
    test('a hash verifies and is salted per password', () {
      final first = hasher.hash('same password');
      final second = hasher.hash('same password');

      expect(hasher.verify('same password', first), isTrue);
      expect(hasher.verify('same password', second), isTrue);
      expect(first, isNot(second), reason: 'each hash must carry its own salt');
    });

    test('a wrong password does not verify', () {
      expect(hasher.verify('wrong', hasher.hash('right')), isFalse);
    });

    test('the encoded form is argon2id with its cost parameters', () {
      final encoded = hasher.hash('x');
      expect(encoded, startsWith(r'$argon2id$v=19$'));
      expect(encoded, contains('t=1'));
      expect(encoded, contains('p=1'));
    });

    test('a malformed hash fails closed rather than throwing', () {
      expect(hasher.verify('x', 'not-a-hash'), isFalse);
      expect(hasher.verify('x', r'$argon2id$broken'), isFalse);
    });

    test('weaker stored parameters are flagged for rehash', () {
      const stronger = PasswordHasher(iterations: 4, memoryPowerOf2: 16, lanes: 4);
      expect(stronger.needsRehash(hasher.hash('x')), isTrue);
      expect(hasher.needsRehash(hasher.hash('x')), isFalse);
    });
  });

  group('§13.2 JWT', () {
    test('round-trips role and device claims', () {
      final claims = jwt.verify(token, now: _now);
      expect(claims.subject, 'worker-1');
      expect(claims.role, WorkerRole.asha);
      expect(claims.deviceId, 'device-1');
    });

    test('a tampered payload is rejected', () {
      final parts = token.split('.');
      final forged = jsonEncode({
        'sub': 'worker-1',
        'role': 'PHC_ADMIN',
        'device_id': 'device-1',
        'typ': 'access',
        'iat': _now.millisecondsSinceEpoch ~/ 1000,
        'exp': _now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
      });
      final tampered = '${parts[0]}.${base64Url.encode(utf8.encode(forged)).replaceAll('=', '')}.${parts[2]}';

      expect(() => jwt.verify(tampered, now: _now), throwsA(isA<JwtException>()));
    });

    test('an expired token is rejected', () {
      expect(
        () => jwt.verify(token, now: _now.add(const Duration(minutes: 16))),
        throwsA(isA<JwtException>()),
      );
    });

    test('a token signed with another secret is rejected', () {
      const other = JwtCodec('different-secret');
      expect(() => other.verify(token, now: _now), throwsA(isA<JwtException>()));
    });
  });

  group('§13.2 login', () {
    test('valid credentials return access and refresh tokens with the role', () async {
      final response = await post('/api/v1/auth/login', {
        'worker_code': 'W-114',
        'password': 'correct horse battery',
        'device_id': 'device-1',
      });

      expect(response.statusCode, 200);
      final body = await jsonOf(response);
      expect(body['role'], 'ASHA');
      expect(body['worker_id'], 'worker-1');
      expect(jwt.verify(body['access_token'] as String, now: _now).role, WorkerRole.asha);
    });

    test('a wrong password is rejected without revealing whether the code exists', () async {
      final wrongPassword = await post('/api/v1/auth/login',
          {'worker_code': 'W-114', 'password': 'nope', 'device_id': 'd'});
      final unknownCode = await post('/api/v1/auth/login',
          {'worker_code': 'W-999', 'password': 'nope', 'device_id': 'd'});

      expect(wrongPassword.statusCode, 401);
      expect(unknownCode.statusCode, 401);
      expect(await wrongPassword.readAsString(), await unknownCode.readAsString());
    });

    test('five failures per account lock further attempts', () async {
      for (var attempt = 0; attempt < 5; attempt++) {
        await post('/api/v1/auth/login',
            {'worker_code': 'W-114', 'password': 'nope', 'device_id': 'd'});
      }
      final response = await post('/api/v1/auth/login',
          {'worker_code': 'W-114', 'password': 'correct horse battery', 'device_id': 'd'});

      expect(response.statusCode, 429);
    });
  });

  group('§13.2 refresh — the long-offline path', () {
    Future<String> loginForRefreshToken() async {
      final body = await jsonOf(await post('/api/v1/auth/login', {
        'worker_code': 'W-114',
        'password': 'correct horse battery',
        'device_id': 'device-1',
      }));
      return body['refresh_token'] as String;
    }

    test('a valid refresh token issues a new access token without a password', () async {
      final refresh = await loginForRefreshToken();
      final response = await post('/api/v1/auth/refresh', {
        'refresh_token': refresh,
        'device_id': 'device-1',
      });

      expect(response.statusCode, 200);
      final body = await jsonOf(response);
      final claims = jwt.verify(body['access_token'] as String, now: _now);
      expect(claims.subject, 'worker-1');
      expect(claims.tokenType, 'access');
    });

    test('a refresh token still works after the access token has expired', () async {
      // The whole point: a worker offline for a fortnight re-authenticates at
      // sync time, not mid-assessment.
      final refresh = await loginForRefreshToken();
      final later = SetuServer(
        repository: repository,
        ruleset: ruleset,
        jwt: jwt,
        clock: () => _now.add(const Duration(days: 20)),
      ).handler;

      final response = await later(Request(
        'POST',
        Uri.parse('http://localhost/api/v1/auth/refresh'),
        body: jsonEncode({'refresh_token': refresh, 'device_id': 'device-1'}),
        headers: {'content-type': 'application/json'},
      ));
      expect(response.statusCode, 200);
    });

    test('a refresh token is bound to its device', () async {
      final refresh = await loginForRefreshToken();
      final response = await post('/api/v1/auth/refresh', {
        'refresh_token': refresh,
        'device_id': 'someone-elses-phone',
      });

      expect(response.statusCode, 401);
      expect((await jsonOf(response))['title'], 'DEVICE_MISMATCH');
    });

    test('an access token cannot be used to refresh', () async {
      final response = await post('/api/v1/auth/refresh', {
        'refresh_token': token,
        'device_id': 'device-1',
      });
      expect(response.statusCode, 401);
    });

    test('a revoked device cannot refresh', () async {
      final refresh = await loginForRefreshToken();
      repository.revokedDevices.add('device-1');
      final response = await post('/api/v1/auth/refresh', {
        'refresh_token': refresh,
        'device_id': 'device-1',
      });
      expect(response.statusCode, 403);
    });
  });

  group('§13.3 authentication on protected routes', () {
    test('an unauthenticated batch is refused', () async {
      final response = await Future<Response>.value(handler(Request(
        'POST',
        Uri.parse('http://localhost/api/v1/sync/batch'),
        body: jsonEncode({'items': <Object>[]}),
      )));
      expect(response.statusCode, 401);
      expect(response.headers['content-type'], contains('application/problem+json'));
    });

    test('a refresh token cannot be used as an access token', () async {
      final refresh = jwt.issue(JwtClaims(
        subject: 'worker-1',
        role: WorkerRole.asha,
        deviceId: 'device-1',
        tokenType: 'refresh',
        issuedAt: _now,
        expiresAt: _now.add(const Duration(days: 30)),
      ));
      expect((await sendBatch(const [], bearer: refresh)).statusCode, 401);
    });

    test('every response carries a request id', () async {
      final response = await sendBatch(const []);
      expect(response.headers['x-request-id'], isNotEmpty);
    });
  });

  group('§12.3 idempotency — the rural retry case', () {
    test('a repeated assessment id returns the original and never a second row', () async {
      final first = await jsonOf(await sendBatch([assessmentItem()]));
      expect((first['results'] as List).first['duplicate'], isFalse);

      // Same id, different content — as would happen if the client retried
      // after a timeout it never saw the response to.
      final second = await jsonOf(await sendBatch([
        assessmentItem(triage: _triage(band: 'GREEN')),
      ]));
      final result = (second['results'] as List).first as Map;

      expect(result['status'], 'ACCEPTED');
      expect(result['duplicate'], isTrue);
      expect(repository.assessments, hasLength(1));
      expect(repository.assessments.values.single.band, 'RED',
          reason: 'the original record must win, not the retry');
    });

    test('a duplicate is a 200, never a 409', () async {
      await sendBatch([assessmentItem()]);
      expect((await sendBatch([assessmentItem()])).statusCode, 200);
    });
  });

  group('§13.3 batch validation', () {
    test('an unsupported schema version is rejected as non-retryable', () async {
      final body = await jsonOf(await sendBatch([
        assessmentItem(payload: _assessmentPayload(schemaVersion: '9.9.9')),
      ]));
      final result = (body['results'] as List).first as Map;

      expect(result['status'], 'REJECTED');
      expect((result['error'] as Map)['code'], 'SCHEMA_VERSION_UNSUPPORTED');
      expect((result['error'] as Map)['retryable'], isFalse);
      expect(repository.assessments, isEmpty);
    });

    test('more than 25 items is rejected', () async {
      final items = [for (var index = 0; index < 26; index++) assessmentItem(id: 'a-$index')];
      final response = await sendBatch(items);

      expect(response.statusCode, 413);
      expect((await jsonOf(response))['retryable'], isFalse);
    });

    test('an unknown item type is rejected without failing the whole batch', () async {
      final body = await jsonOf(await sendBatch([
        {'type': 'SOMETHING_NEW', 'id': 'x-1'},
        assessmentItem(),
      ]));
      final results = body['results'] as List;

      expect((results.first as Map)['status'], 'REJECTED');
      expect((results.last as Map)['status'], 'ACCEPTED');
    });

    test('a revoked device is refused', () async {
      repository.revokedDevices.add('device-1');
      final response = await sendBatch([assessmentItem()]);

      expect(response.statusCode, 403);
      expect(repository.assessments, isEmpty);
    });
  });

  group('§12.5 clock skew', () {
    test('a device clock more than 10 minutes out is tagged, not rejected', () async {
      final body = await jsonOf(await sendBatch([
        assessmentItem(
          payload: _assessmentPayload(createdAtDevice: _now.subtract(const Duration(hours: 3))),
        ),
      ]));

      expect((body['results'] as List).first['clock_skew'], isTrue);
      expect(repository.assessments.values.single.clockSkew, isTrue);
    });

    test('a small drift is not flagged', () async {
      final body = await jsonOf(await sendBatch([
        assessmentItem(
          payload: _assessmentPayload(createdAtDevice: _now.subtract(const Duration(minutes: 4))),
        ),
      ]));
      expect((body['results'] as List).first['clock_skew'], isFalse);
    });

    test('ordering uses server receipt time, not the device clock', () async {
      await sendBatch([
        assessmentItem(
          id: 'a-old-device-clock',
          payload: _assessmentPayload(id: 'a-old-device-clock', createdAtDevice: DateTime.utc(2020)),
        ),
      ]);
      final stored = repository.assessments['a-old-device-clock']!;
      expect(stored.receivedAt, _now);
      expect(stored.createdAtDevice.year, 2020);
    });
  });

  group('§13.5 server-side triage verification', () {
    test('an agreeing band is recorded as verified', () async {
      final body = await jsonOf(await sendBatch([assessmentItem()]));
      expect((body['results'] as List).first['verified'], isTrue);
      expect(repository.assessments.values.single.verifiedBand, 'RED');
    });

    test('a disagreement is recorded rather than silently corrected', () async {
      final body = await jsonOf(await sendBatch([
        assessmentItem(triage: _triage(band: 'GREEN')),
      ]));

      expect((body['results'] as List).first['verified'], isFalse);
      final stored = repository.assessments.values.single;
      expect(stored.band, 'GREEN', reason: 'the band the worker acted on is what is stored');
      expect(stored.verifiedBand, 'RED', reason: 'the server re-run is recorded alongside it');
    });

    test('a different ruleset version is not comparable and is not a defect', () async {
      final body = await jsonOf(await sendBatch([
        assessmentItem(triage: _triage(ruleset: 'imci-mvp-2.0.0')),
      ]));
      expect((body['results'] as List).first['verified'], isNull);
    });
  });

  group('§12.5 patient identity', () {
    Object patientItem({required String id, required String name, int age = 24}) => {
      'type': 'PATIENT',
      'id': id,
      'payload': {'id': id, 'name': name, 'age_months': age, 'village': 'Kondhwa Khurd'},
    };

    test('a suspected duplicate is flagged for a human, never auto-merged', () async {
      await sendBatch([patientItem(id: 'p-1', name: 'Aarav')]);
      final body = await jsonOf(await sendBatch([patientItem(id: 'p-2', name: 'Aarav', age: 25)]));
      final result = (body['results'] as List).first as Map;

      expect(result['possible_duplicate_of'], contains('p-1'));
      expect(repository.patients, hasLength(2), reason: 'both records must survive');
    });

    test('demographics resolve by receipt order, not device clock', () async {
      await sendBatch([patientItem(id: 'p-1', name: 'Aarav')]);
      await sendBatch([patientItem(id: 'p-1', name: 'Aarav Kumar')]);
      expect(repository.patients['p-1']!.payload['name'], 'Aarav Kumar');
    });
  });

  group('§12.4 pull', () {
    ServerFollowup followup(String id, {required DateTime updatedAt, String status = 'NEW'}) =>
        ServerFollowup(
          id: id,
          patientId: 'patient-1',
          sourceAssessmentId: 'assessment-1',
          priority: 'HIGH',
          instruction: 'Re-count respiratory rate',
          dueBy: _now.add(const Duration(days: 1)),
          status: status,
          updatedAt: updatedAt,
        );

    Future<Map<String, dynamic>> pull({String? cursor}) async {
      final uri = Uri.parse('http://localhost/api/v1/sync/pull')
          .replace(queryParameters: cursor == null ? null : {'cursor': cursor});
      final response = await Future<Response>.value(handler(Request(
        'GET',
        uri,
        headers: {'authorization': 'Bearer $token'},
      )));
      expect(response.statusCode, 200);
      return jsonOf(response);
    }

    test('returns follow-ups with a server-generated cursor', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      final body = await pull();

      expect((body['followups'] as List), hasLength(1));
      expect(((body['followups'] as List).first as Map)['instruction'], 'Re-count respiratory rate');
      expect(body['next_cursor'], isNotNull);
    });

    test('the cursor is opaque and not a client clock value', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      final cursor = (await pull())['next_cursor'] as String;

      expect(cursor, isNot(contains('2026')), reason: 'the cursor must not be a readable timestamp');
      expect(() => DateTime.parse(cursor), throwsFormatException);
    });

    test('a device that has caught up gets nothing new', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      final cursor = (await pull())['next_cursor'] as String;

      expect((await pull(cursor: cursor))['followups'], isEmpty);
    });

    test('a row updated after the cursor is delivered exactly once', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      final cursor = (await pull())['next_cursor'] as String;

      repository.followups['f-2'] =
          followup('f-2', updatedAt: _now.add(const Duration(minutes: 5)));

      final second = await pull(cursor: cursor);
      expect((second['followups'] as List), hasLength(1));
      expect(((second['followups'] as List).first as Map)['id'], 'f-2');

      final third = await pull(cursor: second['next_cursor'] as String);
      expect(third['followups'], isEmpty);
    });

    test('two rows sharing a timestamp are not skipped', () async {
      // The reason the cursor is (updated_at, id) and not a bare timestamp.
      repository.followups['f-a'] = followup('f-a', updatedAt: _now);
      repository.followups['f-b'] = followup('f-b', updatedAt: _now);

      final first = await pull();
      expect((first['followups'] as List), hasLength(2));
      expect((await pull(cursor: first['next_cursor'] as String))['followups'], isEmpty);
    });

    test('a malformed cursor causes a full resync rather than an error', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      final body = await pull(cursor: 'not-a-real-cursor');

      expect((body['followups'] as List), hasLength(1));
    });

    test('pull requires authentication', () async {
      final response = await Future<Response>.value(handler(
        Request('GET', Uri.parse('http://localhost/api/v1/sync/pull')),
      ));
      expect(response.statusCode, 401);
    });

    test('acknowledging a follow-up marks it completed for the next pull', () async {
      repository.followups['f-1'] = followup('f-1', updatedAt: _now);
      await sendBatch([
        {'type': 'FOLLOWUP_ACK', 'id': 'ack-1', 'followup_id': 'f-1',
         'completed_by_assessment_id': 'assessment-1'},
      ]);

      expect(repository.followups['f-1']!.status, 'COMPLETED');
    });
  });

  group('§6a the pediatrician queue', () {
    late String doctorToken;

    setUp(() {
      repository.seedWorker(WorkerAccount(
        id: 'doctor-1',
        code: 'D-1',
        name: 'Dr Rao',
        role: WorkerRole.pediatrician,
        passwordHash: hasher.hash('x'),
      ));
      doctorToken = jwt.issue(JwtClaims(
        subject: 'doctor-1',
        role: WorkerRole.pediatrician,
        deviceId: 'clinic-pc',
        issuedAt: _now,
        expiresAt: _now.add(const Duration(minutes: 15)),
      ));
    });

    Future<Response> get(String path, {String? bearer}) => Future<Response>.value(handler(Request(
      'GET',
      Uri.parse('http://localhost$path'),
      headers: {'authorization': 'Bearer ${bearer ?? doctorToken}'},
    )));

    Future<void> seedCase({
      required String id,
      required String band,
      required DateTime receivedAt,
    }) async {
      await repository.upsertAssessment(StoredAssessment(
        id: id,
        patientId: 'patient-1',
        workerId: 'worker-1',
        deviceId: 'device-1',
        payload: _assessmentPayload(id: id),
        triage: _triage(band: band),
        referralText: 'REFER',
        band: band,
        createdAtDevice: _now,
        receivedAt: receivedAt,
      ));
    }

    test('RED comes first, then oldest within a band', () async {
      await seedCase(id: 'g-1', band: 'GREEN', receivedAt: _now);
      await seedCase(id: 'r-late', band: 'RED', receivedAt: _now.add(const Duration(hours: 2)));
      await seedCase(id: 'r-early', band: 'RED', receivedAt: _now);
      await seedCase(id: 'y-1', band: 'YELLOW', receivedAt: _now);

      final body = await jsonOf(await get('/api/v1/cases'));
      final ids = (body['items'] as List).map((item) => (item as Map)['assessment_id']).toList();

      expect(ids, ['r-early', 'r-late', 'y-1', 'g-1']);
      expect(body['total'], 4);
    });

    test('ordering uses server receipt, not the device clock', () async {
      // Both devices claim the same creation time; only receipt differs.
      await seedCase(id: 'second', band: 'RED', receivedAt: _now.add(const Duration(minutes: 30)));
      await seedCase(id: 'first', band: 'RED', receivedAt: _now);

      final body = await jsonOf(await get('/api/v1/cases'));
      expect((body['items'] as List).first['assessment_id'], 'first');
    });

    test('an ASHA cannot read the clinical queue', () async {
      await seedCase(id: 'r-1', band: 'RED', receivedAt: _now);
      final response = await get('/api/v1/cases', bearer: token);

      expect(response.statusCode, 403);
    });

    test('the queue can be filtered to unreviewed cases', () async {
      await seedCase(id: 'r-1', band: 'RED', receivedAt: _now);
      await seedCase(id: 'r-2', band: 'RED', receivedAt: _now.add(const Duration(minutes: 1)));

      await post('/api/v1/cases/r-1/review', {'outcome': 'REVIEWED'}, bearer: doctorToken);

      final body = await jsonOf(await get('/api/v1/cases?status=NEW'));
      expect((body['items'] as List).map((item) => (item as Map)['assessment_id']), ['r-2']);
    });
  });

  group('feature 35 — basic reports', () {
    late String doctorToken;

    setUp(() {
      repository.seedWorker(WorkerAccount(
        id: 'doctor-1', code: 'D-1', name: 'Dr Rao',
        role: WorkerRole.pediatrician, passwordHash: hasher.hash('x'),
      ));
      doctorToken = jwt.issue(JwtClaims(
        subject: 'doctor-1', role: WorkerRole.pediatrician, deviceId: 'clinic-pc',
        issuedAt: _now, expiresAt: _now.add(const Duration(minutes: 15)),
      ));
    });

    Future<void> seed(String id, String band) => repository.upsertAssessment(StoredAssessment(
      id: id, patientId: 'patient-1', workerId: 'worker-1', deviceId: 'device-1',
      payload: _assessmentPayload(id: id), triage: _triage(band: band),
      referralText: '', band: band, createdAtDevice: _now, receivedAt: _now,
    ));

    Future<Map<String, dynamic>> stats() async {
      final response = await Future<Response>.value(handler(Request(
        'GET',
        Uri.parse('http://localhost/api/v1/cases/stats'),
        headers: {'authorization': 'Bearer $doctorToken'},
      )));
      expect(response.statusCode, 200);
      return jsonOf(response);
    }

    test('counts by band and review state', () async {
      await seed('r-1', 'RED');
      await seed('r-2', 'RED');
      await seed('y-1', 'YELLOW');
      await seed('g-1', 'GREEN');
      await post('/api/v1/cases/r-1/review', {'outcome': 'REVIEWED'}, bearer: doctorToken);

      final body = await stats();

      expect(body['total'], 4);
      expect(body['reviewed'], 1);
      expect(body['unreviewed'], 3);
      expect((body['by_band'] as Map)['RED'], {'total': 2, 'unreviewed': 1});
      expect((body['by_band'] as Map)['GREEN'], {'total': 1, 'unreviewed': 1});
    });

    test('an empty service reports zeros rather than failing', () async {
      final body = await stats();
      expect(body['total'], 0);
      expect((body['by_band'] as Map)['RED'], {'total': 0, 'unreviewed': 0});
    });

    test('stats is not readable by an ASHA', () async {
      final response = await Future<Response>.value(handler(Request(
        'GET',
        Uri.parse('http://localhost/api/v1/cases/stats'),
        headers: {'authorization': 'Bearer $token'},
      )));
      expect(response.statusCode, 403);
    });

    test('the stats route is not shadowed by the case-detail wildcard', () async {
      await seed('r-1', 'RED');
      // If `/<id>` matched first, this would 404 for a case named "stats".
      expect((await stats())['total'], 1);
    });
  });

  group('§6a.3 case detail', () {
    late String doctorToken;

    setUp(() async {
      repository.seedWorker(WorkerAccount(
        id: 'doctor-1', code: 'D-1', name: 'Dr Rao',
        role: WorkerRole.pediatrician, passwordHash: hasher.hash('x'),
      ));
      doctorToken = jwt.issue(JwtClaims(
        subject: 'doctor-1', role: WorkerRole.pediatrician, deviceId: 'clinic-pc',
        issuedAt: _now, expiresAt: _now.add(const Duration(minutes: 15)),
      ));
      await sendBatch([assessmentItem()]);
    });

    Future<Map<String, dynamic>> detail(String id) async {
      final response = await Future<Response>.value(handler(Request(
        'GET',
        Uri.parse('http://localhost/api/v1/cases/$id'),
        headers: {'authorization': 'Bearer $doctorToken'},
      )));
      expect(response.statusCode, 200);
      return jsonOf(response);
    }

    test('carries the danger signs that were screened and found ABSENT', () async {
      final body = await detail('assessment-1');
      final signs = ((body['assessment'] as Map)['danger_signs'] as Map);

      expect(signs, isNotEmpty);
      expect((signs['convulsing_now'] as Map)['value'], 'NO',
          reason: 'absence of a danger sign is clinical information the doctor needs');
    });

    test('carries the limitations and caution flags', () async {
      final flags = (await detail('assessment-1'))['flags'] as Map;

      expect(flags.containsKey('clock_skew'), isTrue);
      expect(flags.containsKey('verified'), isTrue);
      expect(flags.containsKey('escalated_by_worker'), isTrue);
      expect(flags.containsKey('floored_by'), isTrue);
      expect(flags['ruleset_unknown'], isFalse);
    });

    test('includes the patient timeline', () async {
      final body = await detail('assessment-1');
      expect((body['history'] as List), hasLength(1));
    });

    test('an unknown case is a 404, not an empty page', () async {
      final response = await Future<Response>.value(handler(Request(
        'GET',
        Uri.parse('http://localhost/api/v1/cases/nope'),
        headers: {'authorization': 'Bearer $doctorToken'},
      )));
      expect(response.statusCode, 404);
    });
  });

  group('§15.3 clinician review', () {
    late String doctorToken;

    setUp(() async {
      repository.seedWorker(WorkerAccount(
        id: 'doctor-1', code: 'D-1', name: 'Dr Rao',
        role: WorkerRole.pediatrician, passwordHash: hasher.hash('x'),
      ));
      doctorToken = jwt.issue(JwtClaims(
        subject: 'doctor-1', role: WorkerRole.pediatrician, deviceId: 'clinic-pc',
        issuedAt: _now, expiresAt: _now.add(const Duration(minutes: 15)),
      ));
      await sendBatch([assessmentItem()]);
    });

    test('recording a review returns its id and marks the case reviewed', () async {
      final response = await post('/api/v1/cases/assessment-1/review',
          {'outcome': 'REVIEWED', 'agreement': 'AGREE'}, bearer: doctorToken);

      expect(response.statusCode, 201);
      expect((await jsonOf(response))['review_id'], isNotEmpty);
      expect(await repository.countCases(reviewed: true), 1);
    });

    test('disagreement is captured as validation data, and never changes the band', () async {
      await post('/api/v1/cases/assessment-1/review', {
        'outcome': 'ESCALATED',
        'agreement': 'SHOULD_BE_HIGHER',
        'clinician_band': 'RED',
        'notes': 'looked worse in person',
      }, bearer: doctorToken);

      final stored = repository.assessments['assessment-1']!;
      expect(stored.band, 'RED', reason: 'the engine band is immutable (SI-7)');

      final review = repository.reviews.values.single;
      expect(review.agreement, 'SHOULD_BE_HIGHER');
      expect(review.clinicianBand, 'RED');
    });

    test('under-triage is flagged in the audit trail (§15.3)', () async {
      // The engine said RED; a clinician saying GREEN is over-triage, not under.
      await post('/api/v1/cases/assessment-1/review', {
        'outcome': 'REVIEWED',
        'agreement': 'SHOULD_BE_LOWER',
        'clinician_band': 'GREEN',
      }, bearer: doctorToken);

      final audit = repository.auditLog.firstWhere((entry) => entry['action'] == 'CASE_REVIEWED');
      expect((audit['detail'] as Map)['under_triage'], isFalse);
      expect((audit['detail'] as Map)['engine_band'], 'RED');
    });

    test('an invalid outcome is rejected', () async {
      final response = await post('/api/v1/cases/assessment-1/review',
          {'outcome': 'LOOKS_FINE'}, bearer: doctorToken);
      expect(response.statusCode, 400);
    });

    test('an ASHA cannot review a case', () async {
      final response = await post('/api/v1/cases/assessment-1/review',
          {'outcome': 'REVIEWED'}, bearer: token);
      expect(response.statusCode, 403);
    });
  });

  group('audit trail', () {
    test('every accepted assessment is audited with its verification outcome', () async {
      await sendBatch([assessmentItem()]);
      expect(repository.auditLog, hasLength(1));
      expect(repository.auditLog.single['action'], 'ASSESSMENT_RECEIVED');
      expect((repository.auditLog.single['detail'] as Map)['verified'], isTrue);
    });
  });

  group('health', () {
    test('reports status and version', () async {
      final response = await Future<Response>.value(
          handler(Request('GET', Uri.parse('http://localhost/api/v1/health'))));
      expect(response.statusCode, 200);
      expect((await jsonOf(response))['status'], 'ok');
    });
  });
}
