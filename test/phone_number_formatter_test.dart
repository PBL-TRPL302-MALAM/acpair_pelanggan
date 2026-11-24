import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/utils/phone_number_formatter.dart';

void main() {
  group('IndonesianPhoneNumberFormatter Tests', () {
    const formatter = IndonesianPhoneNumberFormatter();

    test('Strips leading 0 and formats as 876-5432-2345', () {
      final formatted = IndonesianPhoneNumberFormatter.format('087654322345');
      expect(formatted, equals('876-5432-2345'));
    });

    test('Normalizes phone to 08... format', () {
      final normalized =
          IndonesianPhoneNumberFormatter.toNormalized08('876-5432-2345');
      expect(normalized, equals('087654322345'));

      final normalizedFromZero =
          IndonesianPhoneNumberFormatter.toNormalized08('0876-5432-2345');
      expect(normalizedFromZero, equals('087654322345'));

      final normalizedFrom62 =
          IndonesianPhoneNumberFormatter.toNormalized08('+62 876-5432-2345');
      expect(normalizedFrom62, equals('087654322345'));
    });

    test('Cleans string to digits without leading 0 or 62', () {
      final clean =
          IndonesianPhoneNumberFormatter.clean('+62 876-5432-2345');
      expect(clean, equals('87654322345'));
    });

    test('formatEditUpdate formats progressive typing', () {
      // 1. Ketik '8'
      var res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '8',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      expect(res.text, equals('8'));
      expect(res.selection.end, equals(1));

      // 2. Ketik '76' -> '876'
      res = formatter.formatEditUpdate(
        res,
        const TextEditingValue(
          text: '876',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      expect(res.text, equals('876'));
      expect(res.selection.end, equals(3));

      // 3. Ketik '5' -> '876-5' (kursor otomatis maju melewati strip)
      res = formatter.formatEditUpdate(
        res,
        const TextEditingValue(
          text: '8765',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(res.text, equals('876-5'));
      expect(res.selection.end, equals(5));

      // 4. Lanjutkan sampai '876-5432-2345'
      res = formatter.formatEditUpdate(
        res,
        const TextEditingValue(
          text: '87654322345',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      expect(res.text, equals('876-5432-2345'));
      expect(res.selection.end, equals(13));
    });

    test('formatEditUpdate prevents double zero when typing 0 in empty field',
        () {
      final res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '0',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      expect(res.text, equals(''));
      expect(res.selection.end, equals(0));
    });

    test('formatEditUpdate deletes preceding digit when backspacing on hyphen',
        () {
      // Text sebelumnya '876-5' dengan kursor tepat setelah '-' (offset 4)
      const oldValue = TextEditingValue(
        text: '876-5',
        selection: TextSelection.collapsed(offset: 4),
      );
      // User menekan backspace sehingga '-' terhapus -> '8765' (offset 3)
      const newValue = TextEditingValue(
        text: '8765',
        selection: TextSelection.collapsed(offset: 3),
      );

      final res = formatter.formatEditUpdate(oldValue, newValue);
      // Karakter '6' sebelum strip ikut terhapus, sisa '875', kursor di 2
      expect(res.text, equals('875'));
      expect(res.selection.end, equals(2));
    });
  });
}
