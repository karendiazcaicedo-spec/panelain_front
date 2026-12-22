import 'package:flutter_test/flutter_test.dart';
import 'package:mi_primera_app/core/utils/parsers.dart';

void main() {
  group('parseDecimal', () {
    test('parsea String decimal de FastAPI/Pydantic v2', () {
      expect(parseDecimal('4500.00'), 4500.0);
      expect(parseDecimal('100.50'), 100.5);
      expect(parseDecimal('  12,75  '), 12.75);
    });

    test('parsea num (int y double)', () {
      expect(parseDecimal(4500), 4500.0);
      expect(parseDecimal(12.34), 12.34);
    });

    test('lanza FormatException con valores inválidos', () {
      expect(() => parseDecimal(''), throwsFormatException);
      expect(() => parseDecimal('abc'), throwsFormatException);
      expect(() => parseDecimal(null), throwsFormatException);
    });
  });

  group('tryParseDecimal', () {
    test('acepta punto o coma y retorna null si falla', () {
      expect(tryParseDecimal('4800,50'), 4800.5);
      expect(tryParseDecimal('4800.50'), 4800.5);
      expect(tryParseDecimal(''), isNull);
      expect(tryParseDecimal('xyz'), isNull);
      expect(tryParseDecimal(null), isNull);
    });
  });

  group('formatters', () {
    test('formatDecimalForApi genera dos decimales', () {
      expect(formatDecimalForApi(4500), '4500.00');
      expect(formatDecimalForApi(100.5), '100.50');
    });

    test('toApiDate y formatDate formatean correctamente', () {
      final date = DateTime(2026, 12, 19, 15, 30);
      expect(toApiDate(date), '2026-12-19');
      expect(formatDate(date), '19/12/2026');
      expect(formatDateTime(date), '19/12/2026 15:30');
    });

    test('formatQuantity oculta .00 cuando es entero', () {
      expect(formatQuantity(120.0), '120');
      expect(formatQuantity(100.5), '100.50');
    });

    test('formatCurrency no lanza error de locale', () {
      final whole = formatCurrency(4500);
      final decimal = formatCurrency(4500.75);
      expect(whole, contains('4'));
      expect(whole, contains('500'));
      expect(decimal, contains('75'));
    });
  });
}
