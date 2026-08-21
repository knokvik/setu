import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:postgres/postgres.dart';

import '../security/jwt.dart';
import 'sync_cursor.dart';
import 'sync_repository.dart';

/// Postgres implementation of the §13.4 schema.
///
/// Every write here is an INSERT. There is no UPDATE or DELETE against
/// `assessments` or `audit_log` anywhere in this file, and the migration also
/// revokes those grants and installs triggers — so even a bug here cannot
/// rewrite clinical history (SI-7).
class PostgresSyncRepository implements SyncRepository {
  PostgresSyncRepository(this._connection);

  final Session _connection;

  static Future<Connection> connect(Endpoint endpoint, {ConnectionSettings? settings}) =>
      Connection.open(endpoint, settings: settings);

  @override
  Future<WorkerAccount?> findWorkerByCode(String code) async {
    final rows = await _connection.execute(
      Sql.named('''
        SELECT id, code, name, role, password_hash, phc_id, active
        FROM workers WHERE code = @code
      '''),
      parameters: {'code': code},
    );
    if (rows.isEmpty) return null;

    final row = rows.first.toColumnMap();
    final role = WorkerRoleX.fromWire(row['role']);
    if (role == null) return null;

    return WorkerAccount(
      id: row['id'].toString(),
      code: row['code'] as String,
      name: row['name'] as String,
      role: role,
      passwordHash: row['password_hash'] as String,
      phcId: row['phc_id']?.toString(),
      active: row['active'] as bool? ?? true,
    );
  }

  @override
  Future<StoredAssessment?> findAssessment(String id) async {
    final rows = await _connection.execute(
      Sql.named('SELECT * FROM assessments WHERE id = @id'),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : _toAssessment(rows.first.toColumnMap());
  }

  @override
  Future<StoredAssessment> upsertAssessment(StoredAssessment assessment) async {
    // §12.3 — ON CONFLICT DO NOTHING makes a repeated push a genuine no-op.
    // Crucially it is DO NOTHING, not DO UPDATE: a retry must never overwrite
    // the record the worker actually acted on.
    await _connection.execute(
      Sql.named('''
        INSERT INTO assessments (
          id, patient_id, worker_id, device_id, encounter_type, followup_id,
          supersedes_id, payload, triage, referral_text, band, ruleset_version,
          engine_version, created_at_device, received_at, clock_skew,
          verified, verified_band
        ) VALUES (
          @id, @patient_id, @worker_id, @device_id, @encounter_type, @followup_id,
          @supersedes_id, @payload, @triage, @referral_text, @band, @ruleset_version,
          @engine_version, @created_at_device, @received_at, @clock_skew,
          @verified, @verified_band
        )
        ON CONFLICT (id) DO NOTHING
      '''),
      parameters: {
        'id': assessment.id,
        'patient_id': assessment.patientId,
        'worker_id': assessment.workerId,
        'device_id': assessment.deviceId,
        'encounter_type': assessment.payload['encounter_type'] ?? 'INITIAL',
        'followup_id': assessment.payload['followup_id'],
        'supersedes_id': assessment.supersedesId,
        'payload': jsonEncode(assessment.payload),
        'triage': jsonEncode(assessment.triage),
        'referral_text': assessment.referralText,
        'band': assessment.band,
        'ruleset_version': assessment.triage['ruleset_version'] ?? 'unknown',
        'engine_version': assessment.triage['engine_version'] ?? 'unknown',
        'created_at_device': assessment.createdAtDevice.toUtc(),
        'received_at': assessment.receivedAt.toUtc(),
        'clock_skew': assessment.clockSkew,
        'verified': assessment.verified,
        'verified_band': assessment.verifiedBand,
      },
    );

    // Read back so a duplicate returns the ORIGINAL row, per §12.3.
    return (await findAssessment(assessment.id))!;
  }

  @override
  Future<StoredPatient?> findPatient(String id) async {
    final rows = await _connection.execute(
      Sql.named('SELECT * FROM patients WHERE id = @id'),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : _toPatient(rows.first.toColumnMap());
  }

  @override
  Future<StoredPatient> upsertPatient(StoredPatient patient) async {
    // §12.5 — demographics resolve by SERVER receipt order. Device clocks in
    // the field are unreliable, so `received_at` is the arbiter, and an older
    // arrival never overwrites a newer one.
    await _connection.execute(
      Sql.named('''
        INSERT INTO patients (
          id, local_code, name, age_months, age_is_estimated, sex, village,
          caregiver_contact, created_at, updated_at, received_at, possible_duplicate_of
        ) VALUES (
          @id, @local_code, @name, @age_months, @age_is_estimated, @sex, @village,
          @caregiver_contact, now(), now(), @received_at, @possible_duplicate_of
        )
        ON CONFLICT (id) DO UPDATE SET
          local_code            = EXCLUDED.local_code,
          name                  = EXCLUDED.name,
          age_months            = EXCLUDED.age_months,
          sex                   = EXCLUDED.sex,
          village               = EXCLUDED.village,
          caregiver_contact     = EXCLUDED.caregiver_contact,
          updated_at            = now(),
          received_at           = EXCLUDED.received_at,
          possible_duplicate_of = COALESCE(EXCLUDED.possible_duplicate_of,
                                           patients.possible_duplicate_of)
        WHERE patients.received_at <= EXCLUDED.received_at
      '''),
      parameters: {
        'id': patient.id,
        'local_code': patient.payload['local_code'],
        'name': patient.payload['name'],
        'age_months': (patient.payload['age_months'] as num?)?.toInt() ?? 0,
        'age_is_estimated': patient.payload['age_is_estimated'] ?? true,
        'sex': patient.payload['sex'],
        'village': patient.payload['village'],
        'caregiver_contact': patient.payload['caregiver_contact'],
        'received_at': patient.receivedAt.toUtc(),
        'possible_duplicate_of': patient.possibleDuplicateOf,
      },
    );
    return (await findPatient(patient.id))!;
  }

  @override
  Future<List<StoredPatient>> findDuplicateCandidates(JsonMap payload) async {
    final name = (payload['name'] as String?)?.trim();
    final age = (payload['age_months'] as num?)?.toInt();
    if (name == null || name.isEmpty || age == null) return const [];

    // §12.5 fuzzy match on (name, age ±2, village). Returns candidates for a
    // human to judge — nothing here merges anything.
    final rows = await _connection.execute(
      Sql.named('''
        SELECT * FROM patients
        WHERE id <> @id
          AND lower(btrim(name)) = lower(btrim(@name))
          AND age_months BETWEEN @min_age AND @max_age
          AND (@village::text IS NULL OR village IS NULL OR village = @village)
        LIMIT 10
      '''),
      parameters: {
        'id': payload['id'],
        'name': name,
        'min_age': age - 2,
        'max_age': age + 2,
        'village': payload['village'],
      },
    );
    return rows.map((row) => _toPatient(row.toColumnMap())).toList(growable: false);
  }

  @override
  Future<void> acknowledgeFollowup({
    required String followupId,
    required String assessmentId,
  }) async {
    // Follow-ups are server-owned; the device may only append an
    // acknowledgement or a completing assessment (§12.5).
    await _connection.execute(
      Sql.named('''
        UPDATE followups
        SET status = 'COMPLETED',
            completed_by_assessment_id = NULLIF(@assessment_id, '')::uuid,
            updated_at = now()
        WHERE id = @followup_id AND status <> 'COMPLETED'
      '''),
      parameters: {'followup_id': followupId, 'assessment_id': assessmentId},
    );
  }

  @override
  Future<PullPage> pullForWorker({
    required String workerId,
    String? cursor,
    int limit = 100,
  }) async {
    final since = SyncCursor.decode(cursor);

    // §12.4 — keyset pagination on (updated_at, id). Ordering by the server
    // clock means a device with a wrong clock still catches up exactly once,
    // and the composite key stops two rows sharing a millisecond from being
    // skipped or fetched forever.
    final rows = await _connection.execute(
      Sql.named(
        'SELECT id, patient_id, source_assessment_id, priority, instruction, '
        '       due_by, status, updated_at '
        'FROM followups '
        'WHERE (@since_at::timestamptz IS NULL '
        '       OR (updated_at, id) > (@since_at::timestamptz, @since_id::uuid)) '
        'ORDER BY updated_at ASC, id ASC '
        'LIMIT @limit',
      ),
      parameters: {
        'since_at': since?.updatedAt,
        'since_id': since?.id,
        'limit': limit,
      },
    );

    final followups = rows.map((row) {
      final map = row.toColumnMap();
      return ServerFollowup(
        id: map['id'].toString(),
        patientId: map['patient_id'].toString(),
        sourceAssessmentId: map['source_assessment_id']?.toString() ?? '',
        priority: map['priority'] as String? ?? 'NORMAL',
        instruction: map['instruction'] as String? ?? '',
        dueBy: map['due_by'] as DateTime,
        status: map['status'] as String? ?? 'NEW',
        updatedAt: map['updated_at'] as DateTime,
      );
    }).toList(growable: false);

    return PullPage(
      followups: followups,
      nextCursor: followups.isEmpty
          ? cursor
          : SyncCursor.encode(followups.last.updatedAt, followups.last.id),
    );
  }

  @override
  Future<void> recordAudit({
    required String action,
    required String actorId,
    required String entityId,
    JsonMap? detail,
  }) async {
    await _connection.execute(
      Sql.named('''
        INSERT INTO audit_log (action, actor_id, entity_id, detail)
        VALUES (@action, NULLIF(@actor_id, '')::uuid, @entity_id, @detail)
      '''),
      parameters: {
        'action': action,
        'actor_id': actorId,
        'entity_id': entityId,
        'detail': detail == null ? null : jsonEncode(detail),
      },
    );
  }

  /// §6a.2 — RED first, then oldest by server receipt. The band ordering is a
  /// CASE rather than an alphabetic sort so GREEN never outranks RED.
  static const _bandOrder =
      "CASE band WHEN 'RED' THEN 0 WHEN 'YELLOW' THEN 1 WHEN 'GREEN' THEN 2 ELSE 9 END";

  @override
  Future<List<CaseSummaryRow>> listCases({
    String? band,
    bool? reviewed,
    int page = 1,
    int pageSize = 25,
  }) async {
    final rows = await _connection.execute(
      Sql.named(
        'SELECT a.id, a.band, a.received_at, a.created_at_device, a.patient_id, '
        '       a.clock_skew, a.verified, a.triage, a.payload, '
        '       p.local_code, '
        '       EXISTS (SELECT 1 FROM reviews r WHERE r.assessment_id = a.id) AS reviewed '
        'FROM assessments a '
        'LEFT JOIN patients p ON p.id = a.patient_id '
        'WHERE (@band::text IS NULL OR a.band = @band) '
        '  AND (@reviewed::boolean IS NULL '
        '       OR EXISTS (SELECT 1 FROM reviews r WHERE r.assessment_id = a.id) = @reviewed) '
        'ORDER BY $_bandOrder, a.received_at ASC '
        'LIMIT @limit OFFSET @offset',
      ),
      parameters: {
        'band': band,
        'reviewed': reviewed,
        'limit': pageSize,
        'offset': (page - 1) * pageSize,
      },
    );

    return rows.map((row) {
      final map = row.toColumnMap();
      final triage = _json(map['triage']);
      final payload = _json(map['payload']);
      final fired = (triage['fired_rules'] as List?) ?? const [];
      return CaseSummaryRow(
        assessmentId: map['id'].toString(),
        band: map['band'] as String,
        receivedAt: map['received_at'] as DateTime,
        createdAtDevice: map['created_at_device'] as DateTime,
        patientId: map['patient_id'].toString(),
        patientLocalCode: map['local_code'] as String?,
        ageMonths: ((payload['patient'] as Map?)?['age_months'] as num?)?.toInt(),
        primaryReason: fired.isEmpty ? null : (fired.first as Map)['reason_text'] as String?,
        reviewed: map['reviewed'] as bool? ?? false,
        clockSkew: map['clock_skew'] as bool? ?? false,
        verified: map['verified'] as bool?,
        escalatedByWorker: triage['escalated_by_worker'] == true,
        rulesetKnown: map['verified'] != null,
      );
    }).toList(growable: false);
  }

  @override
  Future<int> countCases({String? band, bool? reviewed}) async {
    final rows = await _connection.execute(
      Sql.named(
        'SELECT count(*) AS total FROM assessments a '
        'WHERE (@band::text IS NULL OR a.band = @band) '
        '  AND (@reviewed::boolean IS NULL '
        '       OR EXISTS (SELECT 1 FROM reviews r WHERE r.assessment_id = a.id) = @reviewed)',
      ),
      parameters: {'band': band, 'reviewed': reviewed},
    );
    return (rows.first.toColumnMap()['total'] as num).toInt();
  }

  @override
  Future<List<StoredAssessment>> historyForPatient(String patientId) async {
    final rows = await _connection.execute(
      Sql.named(
        'SELECT * FROM assessments WHERE patient_id = @patient_id '
        'ORDER BY received_at ASC',
      ),
      parameters: {'patient_id': patientId},
    );
    return rows.map((row) => _toAssessment(row.toColumnMap())).toList(growable: false);
  }

  @override
  Future<List<CaseReview>> reviewsFor(String assessmentId) async {
    final rows = await _connection.execute(
      Sql.named(
        'SELECT * FROM reviews WHERE assessment_id = @id ORDER BY created_at ASC',
      ),
      parameters: {'id': assessmentId},
    );
    return rows.map((row) => _toReview(row.toColumnMap())).toList(growable: false);
  }

  @override
  Future<CaseReview> addReview(CaseReview review) async {
    final rows = await _connection.execute(
      Sql.named(
        'INSERT INTO reviews (id, assessment_id, reviewer_id, outcome, agreement, '
        '                     clinician_band, notes, created_at) '
        'VALUES (gen_random_uuid(), @assessment_id, @reviewer_id::uuid, @outcome, '
        '        @agreement, @clinician_band, @notes, @created_at) '
        'RETURNING *',
      ),
      parameters: {
        'assessment_id': review.assessmentId,
        'reviewer_id': review.reviewerId,
        'outcome': review.outcome,
        'agreement': review.agreement,
        'clinician_band': review.clinicianBand,
        'notes': review.notes,
        'created_at': review.createdAt.toUtc(),
      },
    );
    return _toReview(rows.first.toColumnMap());
  }

  static CaseReview _toReview(Map<String, dynamic> row) => CaseReview(
    id: row['id'].toString(),
    assessmentId: row['assessment_id'].toString(),
    reviewerId: row['reviewer_id'].toString(),
    outcome: row['outcome'] as String,
    agreement: row['agreement'] as String?,
    clinicianBand: row['clinician_band'] as String?,
    notes: row['notes'] as String?,
    createdAt: row['created_at'] as DateTime,
  );

  @override
  Future<bool> isDeviceRevoked(String deviceId) async {
    final rows = await _connection.execute(
      Sql.named('SELECT revoked FROM devices WHERE id = @id'),
      parameters: {'id': deviceId},
    );
    if (rows.isEmpty) return false;
    return rows.first.toColumnMap()['revoked'] as bool? ?? false;
  }

  @override
  Future<void> touchDevice({
    required String deviceId,
    required String workerId,
    String? appVersion,
  }) async {
    await _connection.execute(
      Sql.named('''
        INSERT INTO devices (id, worker_id, last_seen_at, app_version)
        VALUES (@id, NULLIF(@worker_id, '')::uuid, now(), @app_version)
        ON CONFLICT (id) DO UPDATE SET
          last_seen_at = now(),
          app_version  = COALESCE(EXCLUDED.app_version, devices.app_version)
      '''),
      parameters: {'id': deviceId, 'worker_id': workerId, 'app_version': appVersion},
    );
  }

  static StoredAssessment _toAssessment(Map<String, dynamic> row) => StoredAssessment(
    id: row['id'].toString(),
    patientId: row['patient_id'].toString(),
    workerId: row['worker_id'].toString(),
    deviceId: row['device_id']?.toString() ?? '',
    payload: _json(row['payload']),
    triage: _json(row['triage']),
    referralText: row['referral_text'] as String? ?? '',
    band: row['band'] as String,
    createdAtDevice: row['created_at_device'] as DateTime,
    receivedAt: row['received_at'] as DateTime,
    supersedesId: row['supersedes_id']?.toString(),
    clockSkew: row['clock_skew'] as bool? ?? false,
    verified: row['verified'] as bool?,
    verifiedBand: row['verified_band'] as String?,
  );

  static StoredPatient _toPatient(Map<String, dynamic> row) => StoredPatient(
    id: row['id'].toString(),
    receivedAt: row['received_at'] as DateTime,
    possibleDuplicateOf: row['possible_duplicate_of']?.toString(),
    payload: {
      'id': row['id'].toString(),
      'local_code': row['local_code'],
      'name': row['name'],
      'age_months': row['age_months'],
      'sex': row['sex'],
      'village': row['village'],
      'caregiver_contact': row['caregiver_contact'],
    },
  );

  static JsonMap _json(Object? value) {
    if (value is Map) return value.cast<String, dynamic>();
    if (value is String) return (jsonDecode(value) as Map).cast<String, dynamic>();
    return const {};
  }
}
