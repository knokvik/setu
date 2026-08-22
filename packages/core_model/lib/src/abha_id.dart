/// Optional ABHA identity (Ayushman Bharat Health Account).
///
/// Two shapes are accepted:
///   * ABHA **number** — 14 digits, usually shown as `12-3456-7890-1234`
///   * ABHA **address** — `name@abdm`, `name@sbx`
///
/// A 12-digit input is rejected outright. That is an Aadhaar number, and the
/// locked product decision is ABHA-optional with **no Aadhaar storage** — so
/// the failure has to be loud rather than silently persisted.
enum AbhaValidation { valid, empty, looksLikeAadhaar, wrongLength, badFormat }

extension AbhaValidationX on AbhaValidation {
  bool get isValid => this == AbhaValidation.valid;
}

abstract final class AbhaId {
  static const numberLength = 14;
  static const aadhaarLength = 12;

  /// Strips the separators people type, leaving digits or the address form.
  static String normalise(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return trimmed.toLowerCase();
    return trimmed.replaceAll(RegExp(r'[\s\-]'), '');
  }

  static AbhaValidation validate(String? input) {
    if (input == null || input.trim().isEmpty) return AbhaValidation.empty;
    final clean = normalise(input);

    if (clean.contains('@')) {
      final parts = clean.split('@');
      if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
        return AbhaValidation.badFormat;
      }
      return RegExp(r'^[a-z0-9._]+$').hasMatch(parts[0])
          ? AbhaValidation.valid
          : AbhaValidation.badFormat;
    }

    if (!RegExp(r'^\d+$').hasMatch(clean)) return AbhaValidation.badFormat;
    if (clean.length == aadhaarLength) return AbhaValidation.looksLikeAadhaar;
    if (clean.length != numberLength) return AbhaValidation.wrongLength;
    return AbhaValidation.valid;
  }

  /// `12-3456-7890-1234` for a number; addresses are returned unchanged.
  static String format(String input) {
    final clean = normalise(input);
    if (clean.contains('@') || clean.length != numberLength) return clean;
    return '${clean.substring(0, 2)}-${clean.substring(2, 6)}'
        '-${clean.substring(6, 10)}-${clean.substring(10)}';
  }

  /// What a worker sees when the number must not be shown in full.
  static String mask(String input) {
    final clean = normalise(input);
    if (clean.contains('@')) {
      final parts = clean.split('@');
      final name = parts[0];
      final shown = name.length <= 2 ? name : name.substring(0, 2);
      return '$shown${'*' * (name.length - shown.length)}@${parts[1]}';
    }
    if (clean.length != numberLength) return clean;
    return '**-****-****-${clean.substring(10)}';
  }
}
