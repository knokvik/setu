import 'dart:math';

import 'package:core_model/core_model.dart';

/// A referral ticket issued offline at the moment a band is shown.
///
/// The ticket is the handoff between the ASHA and the PHC. It has to survive a
/// journey with no network on either end, so everything a clerk or doctor needs
/// to act travels *inside* it — nothing here resolves against a server.
class ReferralTicket {
  const ReferralTicket({
    required this.ticketId,
    required this.shortCode,
    required this.assessmentId,
    required this.patientId,
    required this.band,
    required this.issuedAt,
    this.patientLocalCode,
    this.ageMonths,
    this.sex = PatientSex.unknown,
    this.primaryRuleId,
    this.status = TicketStatus.issued,
  });

  final String ticketId;

  /// Human-readable, unambiguous, checksummed. Written on paper and read aloud.
  final String shortCode;
  final String assessmentId;
  final String patientId;
  final TriageBand band;
  final DateTime issuedAt;
  final String? patientLocalCode;
  final int? ageMonths;
  final PatientSex sex;
  final String? primaryRuleId;
  final TicketStatus status;

  ReferralTicket copyWith({TicketStatus? status}) => ReferralTicket(
    ticketId: ticketId,
    shortCode: shortCode,
    assessmentId: assessmentId,
    patientId: patientId,
    band: band,
    issuedAt: issuedAt,
    patientLocalCode: patientLocalCode,
    ageMonths: ageMonths,
    sex: sex,
    primaryRuleId: primaryRuleId,
    status: status ?? this.status,
  );

  JsonMap toJson() => {
    'ticket_id': ticketId,
    'short_code': shortCode,
    'assessment_id': assessmentId,
    'patient_id': patientId,
    'band': band.wireName,
    'issued_at': issuedAt.toUtc().toIso8601String(),
    'patient_local_code': patientLocalCode,
    'age_months': ageMonths,
    'sex': sex.wireName,
    'primary_rule_id': primaryRuleId,
    'status': status.wireName,
  };

  factory ReferralTicket.fromJson(JsonMap json) => ReferralTicket(
    ticketId: json['ticket_id'] as String,
    shortCode: json['short_code'] as String,
    assessmentId: json['assessment_id'] as String,
    patientId: json['patient_id'] as String,
    band: TriageBandX.fromWire(json['band']),
    issuedAt: DateTime.parse(json['issued_at'] as String),
    patientLocalCode: json['patient_local_code'] as String?,
    ageMonths: (json['age_months'] as num?)?.toInt(),
    sex: PatientSexX.fromWire(json['sex']),
    primaryRuleId: json['primary_rule_id'] as String?,
    status: TicketStatusX.fromWire(json['status']),
  );
}

enum TicketStatus { issued, presented, seen, closed }

extension TicketStatusX on TicketStatus {
  String get wireName => switch (this) {
    TicketStatus.issued => 'ISSUED',
    TicketStatus.presented => 'PRESENTED',
    TicketStatus.seen => 'SEEN',
    TicketStatus.closed => 'CLOSED',
  };

  static TicketStatus fromWire(Object? value) =>
      TicketStatus.values.firstWhere((s) => s.wireName == value, orElse: () => TicketStatus.issued);
}

/// Short codes a person can read aloud, write down, and type back correctly.
///
/// Uses Crockford Base32, which omits I, L, O and U — the characters people
/// confuse with 1, 0 and each other when reading handwriting in poor light. A
/// weighted check character catches both single-character mistakes and the
/// transpositions that dominate hand-copied codes.
abstract final class TicketShortCode {
  static const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const bodyLength = 6;

  /// The checksum is taken modulo 37 — a prime — because a composite modulus
  /// silently misses errors: with mod 32, changing a character by 16 at an
  /// even-weighted position leaves the sum unchanged. A prime modulus makes
  /// every single-character error and every transposition detectable.
  static const _checkModulus = 37;

  /// Generates a code of the form `ABC-DEFG`, where the final character is a
  /// checksum over the preceding six.
  ///
  /// Bodies whose checksum falls outside the 32-symbol alphabet are discarded
  /// rather than encoded with Crockford's extra check symbols (`*~\$=U`), which
  /// are awkward to write on a paper form.
  static String generate({Random? random}) {
    final source = random ?? Random.secure();

    while (true) {
      final body = List.generate(
        bodyLength,
        (_) => alphabet[source.nextInt(alphabet.length)],
      ).join();
      final checksum = _checksum(body);
      if (checksum < alphabet.length) return format(body + alphabet[checksum]);
    }
  }

  /// Inserts the display hyphen. Storage and comparison always use the
  /// unformatted form.
  static String format(String raw) {
    final clean = normalise(raw);
    if (clean.length != bodyLength + 1) return clean;
    return '${clean.substring(0, 3)}-${clean.substring(3)}';
  }

  /// Accepts what a human typed — lower case, spaces, hyphens, and the classic
  /// O-for-0 and I-for-1 substitutions — and returns the canonical form.
  static String normalise(String input) {
    final buffer = StringBuffer();
    for (final rune in input.toUpperCase().runes) {
      final char = String.fromCharCode(rune);
      final mapped = switch (char) {
        'O' => '0',
        'I' || 'L' => '1',
        'U' => 'V',
        _ => char,
      };
      if (alphabet.contains(mapped)) buffer.write(mapped);
    }
    return buffer.toString();
  }

  /// True when the code is well-formed and its check character agrees.
  static bool isValid(String input) {
    final clean = normalise(input);
    if (clean.length != bodyLength + 1) return false;

    final checksum = _checksum(clean.substring(0, bodyLength));
    if (checksum >= alphabet.length) return false;
    return clean[bodyLength] == alphabet[checksum];
  }

  static int _checksum(String body) {
    var sum = 0;
    for (var index = 0; index < body.length; index++) {
      // Position weighting is what makes a transposition detectable: swapping
      // two characters changes the weighted sum.
      sum += alphabet.indexOf(body[index]) * (index + 1);
    }
    return sum % _checkModulus;
  }
}

/// The payload encoded into the ticket's QR code.
///
/// Deliberately self-contained: a PHC with no connectivity scans it and can act.
/// Equally deliberately, it carries **no direct identifiers** — no child's name
/// and no caregiver phone number. A QR code can be photographed by anyone who
/// sees the paper, so it holds the same fields §11.3 permits over SMS.
abstract final class TicketQrPayload {
  static const prefix = 'SETU1';
  static const separator = '|';

  static String encode(ReferralTicket ticket) => [
    prefix,
    ticket.shortCode.replaceAll('-', ''),
    ticket.band.wireName,
    ticket.patientLocalCode ?? '',
    ticket.ageMonths?.toString() ?? '',
    ticket.sex.wireName,
    // Minutes since epoch keeps the QR dense enough to scan on cheap paper.
    (ticket.issuedAt.toUtc().millisecondsSinceEpoch ~/ 60000).toString(),
    ticket.primaryRuleId ?? '',
    ticket.assessmentId,
  ].join(separator);

  /// Returns null for anything that is not a Setu ticket, so a scanner can say
  /// "not a Setu code" rather than showing a half-parsed clinical record.
  static ScannedTicket? decode(String raw) {
    final parts = raw.trim().split(separator);
    if (parts.length < 9 || parts.first != prefix) return null;
    if (!TicketShortCode.isValid(parts[1])) return null;

    final issuedMinutes = int.tryParse(parts[6]);
    return ScannedTicket(
      shortCode: TicketShortCode.format(parts[1]),
      band: TriageBandX.fromWire(parts[2]),
      patientLocalCode: parts[3].isEmpty ? null : parts[3],
      ageMonths: int.tryParse(parts[4]),
      sex: PatientSexX.fromWire(parts[5]),
      issuedAt: issuedMinutes == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(issuedMinutes * 60000, isUtc: true),
      primaryRuleId: parts[7].isEmpty ? null : parts[7],
      assessmentId: parts[8],
    );
  }
}

class ScannedTicket {
  const ScannedTicket({
    required this.shortCode,
    required this.band,
    required this.assessmentId,
    this.patientLocalCode,
    this.ageMonths,
    this.sex = PatientSex.unknown,
    this.issuedAt,
    this.primaryRuleId,
  });

  final String shortCode;
  final TriageBand band;
  final String assessmentId;
  final String? patientLocalCode;
  final int? ageMonths;
  final PatientSex sex;
  final DateTime? issuedAt;
  final String? primaryRuleId;
}
