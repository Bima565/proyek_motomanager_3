import 'package:flutter_test/flutter_test.dart';
import 'package:proyek_motomanager_3/components/rupiah_formatter.dart';

void main() {
  group('formatRibuan', () {
    test('formats zero', () {
      expect(formatRibuan(0), '0');
    });

    test('adds thousand separators', () {
      expect(formatRibuan(45000), '45.000');
      expect(formatRibuan(1234567), '1.234.567');
      expect(formatRibuan(999), '999');
    });

    test('keeps negative sign', () {
      expect(formatRibuan(-45000), '-45.000');
    });
  });

  group('formatRupiah', () {
    test('prefixes with Rp', () {
      expect(formatRupiah(45000), 'Rp 45.000');
      expect(formatRupiah(0), 'Rp 0');
    });
  });
}
