import 'package:core_model/core_model.dart';
import 'package:test/test.dart';

void main() {
  group('accepts a real ABHA', () {
    test('a 14-digit number, however it was typed', () {
      for (final input in const [
        '12345678901234',
        '12-3456-7890-1234',
        '12 3456 7890 1234',
        '  12345678901234  ',
      ]) {
        expect(AbhaId.validate(input), AbhaValidation.valid, reason: input);
      }
    });

    test('an ABHA address', () {
      for (final input in const ['sunita@abdm', 'aarav.k@sbx', 'user_1@abdm', 'SUNITA@ABDM']) {
        expect(AbhaId.validate(input), AbhaValidation.valid, reason: input);
      }
    });
  });

  group('refuses Aadhaar', () {
    test('a 12-digit number is rejected as Aadhaar, not stored', () {
      // The locked decision is ABHA-optional with no Aadhaar storage, so this
      // must fail loudly rather than being accepted as "some id".
      expect(AbhaId.validate('123456789012'), AbhaValidation.looksLikeAadhaar);
      expect(AbhaId.validate('1234 5678 9012'), AbhaValidation.looksLikeAadhaar);
    });

    test('the rejection is distinguishable from a typo', () {
      expect(AbhaId.validate('123456789012'), isNot(AbhaValidation.wrongLength));
    });
  });

  group('rejects malformed input', () {
    test('wrong-length digit strings', () {
      expect(AbhaId.validate('123'), AbhaValidation.wrongLength);
      expect(AbhaId.validate('123456789012345'), AbhaValidation.wrongLength);
    });

    test('letters in a number', () {
      expect(AbhaId.validate('12345678901abc'), AbhaValidation.badFormat);
    });

    test('a broken address', () {
      expect(AbhaId.validate('@abdm'), AbhaValidation.badFormat);
      expect(AbhaId.validate('sunita@'), AbhaValidation.badFormat);
      expect(AbhaId.validate('a@b@c'), AbhaValidation.badFormat);
    });

    test('empty is empty, not invalid — the field is optional', () {
      expect(AbhaId.validate(null), AbhaValidation.empty);
      expect(AbhaId.validate('   '), AbhaValidation.empty);
      expect(AbhaValidation.empty.isValid, isFalse);
    });
  });

  group('display', () {
    test('formats a number the way the card shows it', () {
      expect(AbhaId.format('12345678901234'), '12-3456-7890-1234');
      expect(AbhaId.format('12-3456-7890-1234'), '12-3456-7890-1234');
    });

    test('leaves an address alone', () {
      expect(AbhaId.format('sunita@abdm'), 'sunita@abdm');
    });

    test('masks all but the last four digits', () {
      expect(AbhaId.mask('12345678901234'), '**-****-****-1234');
    });

    test('masks an address without hiding the domain', () {
      expect(AbhaId.mask('sunita@abdm'), 'su****@abdm');
    });
  });
}
