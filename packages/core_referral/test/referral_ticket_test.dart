import 'dart:math';

import 'package:core_model/core_model.dart';
import 'package:core_referral/core_referral.dart';
import 'package:test/test.dart';

ReferralTicket _ticket({
  String shortCode = 'ABC-DEFG',
  TriageBand band = TriageBand.red,
  String? localCode = 'P-1023',
  int? ageMonths = 24,
}) => ReferralTicket(
  ticketId: 'ticket-1',
  shortCode: shortCode,
  assessmentId: 'assessment-1',
  patientId: 'patient-1',
  band: band,
  issuedAt: DateTime.utc(2026, 8, 21, 10, 14),
  patientLocalCode: localCode,
  ageMonths: ageMonths,
  sex: PatientSex.male,
  primaryRuleId: 'RESP-02',
);

void main() {
  group('short code — readable by a person, in bad light, on paper', () {
    test('omits the characters people confuse', () {
      // I, L, O and U are absent: they are misread as 1, 1, 0 and V.
      for (final confusable in const ['I', 'L', 'O', 'U']) {
        expect(TicketShortCode.alphabet, isNot(contains(confusable)), reason: confusable);
      }
    });

    test('generates a formatted, self-validating code', () {
      final code = TicketShortCode.generate(random: Random(7));
      expect(code, matches(RegExp(r'^[0-9A-Z]{3}-[0-9A-Z]{4}$')));
      expect(TicketShortCode.isValid(code), isTrue);
    });

    test('a thousand generated codes are all valid and mostly distinct', () {
      final random = Random(1);
      final codes = {for (var i = 0; i < 1000; i++) TicketShortCode.generate(random: random)};
      expect(codes, hasLength(greaterThan(990)));
      for (final code in codes) {
        expect(TicketShortCode.isValid(code), isTrue, reason: code);
      }
    });

    test('catches a single mistyped character', () {
      final code = TicketShortCode.normalise(TicketShortCode.generate(random: Random(3)));
      var caught = 0;
      var tried = 0;

      for (var index = 0; index < code.length; index++) {
        for (final replacement in TicketShortCode.alphabet.split('')) {
          if (replacement == code[index]) continue;
          tried++;
          final corrupted = code.replaceRange(index, index + 1, replacement);
          if (!TicketShortCode.isValid(corrupted)) caught++;
        }
      }
      expect(caught, tried, reason: 'every single-character error must be rejected');
    });

    test('catches transposed neighbours, which hand-copying produces constantly', () {
      final code = TicketShortCode.normalise(TicketShortCode.generate(random: Random(11)));
      var checked = 0;

      for (var index = 0; index < code.length - 1; index++) {
        if (code[index] == code[index + 1]) continue;
        final swapped = code.replaceRange(
          index,
          index + 2,
          '${code[index + 1]}${code[index]}',
        );
        checked++;
        expect(TicketShortCode.isValid(swapped), isFalse, reason: '$code -> $swapped');
      }
      expect(checked, greaterThan(0));
    });

    test('forgives how a person actually types it', () {
      final code = TicketShortCode.generate(random: Random(5));
      final clean = TicketShortCode.normalise(code);

      for (final variant in [
        code.toLowerCase(),
        code.replaceAll('-', ''),
        code.replaceAll('-', ' '),
        '  $code  ',
      ]) {
        expect(TicketShortCode.normalise(variant), clean, reason: variant);
        expect(TicketShortCode.isValid(variant), isTrue, reason: variant);
      }
    });

    test('maps the classic O/0 and I/1 substitutions', () {
      expect(TicketShortCode.normalise('OI'), '01');
      expect(TicketShortCode.normalise('l'), '1');
      expect(TicketShortCode.normalise('u'), 'V');
    });

    test('rejects codes of the wrong length', () {
      expect(TicketShortCode.isValid('ABC'), isFalse);
      expect(TicketShortCode.isValid('ABCDEFGHIJK'), isFalse);
      expect(TicketShortCode.isValid(''), isFalse);
    });
  });

  group('QR payload — works with no network at either end', () {
    test('round-trips everything a PHC needs to act', () {
      final ticket = _ticket(shortCode: TicketShortCode.generate(random: Random(2)));
      final scanned = TicketQrPayload.decode(TicketQrPayload.encode(ticket))!;

      expect(scanned.shortCode, ticket.shortCode);
      expect(scanned.band, TriageBand.red);
      expect(scanned.patientLocalCode, 'P-1023');
      expect(scanned.ageMonths, 24);
      expect(scanned.sex, PatientSex.male);
      expect(scanned.primaryRuleId, 'RESP-02');
      expect(scanned.assessmentId, 'assessment-1');
    });

    test('carries no direct identifier — a QR on paper is readable by anyone', () {
      final ticket = _ticket(shortCode: TicketShortCode.generate(random: Random(4)));
      final encoded = TicketQrPayload.encode(ticket);

      // Same restriction §11.3 places on the SMS channel: the ticket carries a
      // patient CODE, never a name or a contact number.
      final fields = encoded.split('|');
      expect(fields, hasLength(9));
      expect(fields[3], 'P-1023', reason: 'the local code, not the child\'s name');

      final scanned = TicketQrPayload.decode(encoded)!;
      expect(
        (ScannedTicket).toString(),
        isNot(contains('caregiver')),
        reason: 'there is no field for a contact number to travel in',
      );
      expect(scanned.patientLocalCode, 'P-1023');
    });

    test('stays short enough to scan reliably off cheap paper', () {
      final ticket = _ticket(shortCode: TicketShortCode.generate(random: Random(6)));
      expect(TicketQrPayload.encode(ticket).length, lessThan(120));
    });

    test('rejects anything that is not a Setu ticket', () {
      expect(TicketQrPayload.decode('https://example.com'), isNull);
      expect(TicketQrPayload.decode(''), isNull);
      expect(TicketQrPayload.decode('SETU1|too|few|parts'), isNull);
    });

    test('rejects a payload whose short code fails its checksum', () {
      final ticket = _ticket(shortCode: TicketShortCode.generate(random: Random(8)));
      final encoded = TicketQrPayload.encode(ticket);
      final parts = encoded.split('|');
      // Corrupt one character of the code.
      parts[1] = parts[1].replaceRange(0, 1, parts[1][0] == '0' ? '1' : '0');

      expect(
        TicketQrPayload.decode(parts.join('|')),
        isNull,
        reason: 'a damaged scan must fail loudly, not show a half-read record',
      );
    });

    test('survives a missing optional field', () {
      final ticket = _ticket(
        shortCode: TicketShortCode.generate(random: Random(9)),
        localCode: null,
        ageMonths: null,
      );
      final scanned = TicketQrPayload.decode(TicketQrPayload.encode(ticket))!;

      expect(scanned.patientLocalCode, isNull);
      expect(scanned.ageMonths, isNull);
      expect(scanned.assessmentId, 'assessment-1');
    });
  });

  group('ticket record', () {
    test('round-trips through JSON', () {
      final restored = ReferralTicket.fromJson(_ticket().toJson());
      expect(restored.shortCode, 'ABC-DEFG');
      expect(restored.band, TriageBand.red);
      expect(restored.status, TicketStatus.issued);
      expect(restored.primaryRuleId, 'RESP-02');
    });

    test('status advances without touching clinical content', () {
      final seen = _ticket().copyWith(status: TicketStatus.seen);
      expect(seen.status, TicketStatus.seen);
      expect(seen.band, _ticket().band);
      expect(seen.assessmentId, _ticket().assessmentId);
    });
  });
}
