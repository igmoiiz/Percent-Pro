import 'package:flutter_test/flutter_test.dart';
import 'package:percent_pro/providers/calculator_provider.dart';

void main() {
  final calc = CalculatorProvider();

  group('parseNumber', () {
    test('plain and decimal numbers', () {
      expect(CalculatorProvider.parseNumber('240'), 240);
      expect(CalculatorProvider.parseNumber(' 12.5 '), 12.5);
      expect(CalculatorProvider.parseNumber('-3'), -3);
    });

    test('comma as decimal separator', () {
      expect(CalculatorProvider.parseNumber('12,5'), 12.5);
    });

    test('thousands separators', () {
      expect(CalculatorProvider.parseNumber('1,234.50'), 1234.5);
      expect(CalculatorProvider.parseNumber('1 234'), 1234);
    });

    test('invalid input returns null', () {
      expect(CalculatorProvider.parseNumber(''), isNull);
      expect(CalculatorProvider.parseNumber('   '), isNull);
      expect(CalculatorProvider.parseNumber('abc'), isNull);
      expect(CalculatorProvider.parseNumber('1.2.3'), isNull);
      expect(CalculatorProvider.parseNumber('-'), isNull);
    });
  });

  group('calculations', () {
    test('percentage of a number', () {
      expect(calc.calcPercentageOf(240, 15), closeTo(36, 1e-9));
    });

    test('percentage change', () {
      expect(calc.calcChangePercentage(100, 125), closeTo(25, 1e-9));
      expect(calc.calcChangePercentage(200, 150), closeTo(-25, 1e-9));
      expect(calc.calcChangePercentage(0, 50), 0);
    });

    test('discount and savings', () {
      expect(calc.calcDiscount(80, 25), closeTo(60, 1e-9));
      expect(calc.calcSavings(80, 25), closeTo(20, 1e-9));
    });

    test('original price before tax or discount', () {
      expect(calc.calcOriginalPrice(115, 15, true), closeTo(100, 1e-9));
      expect(calc.calcOriginalPrice(80, 20, false), closeTo(100, 1e-9));
      expect(calc.calcOriginalPrice(80, 100, false), 0);
    });

    test('tip and split', () {
      expect(calc.calcTipAmount(200, 10), closeTo(20, 1e-9));
      expect(calc.calcTotalWithTip(200, 10), closeTo(220, 1e-9));
      expect(calc.calcPerPerson(200, 10, 4), closeTo(55, 1e-9));
      expect(calc.calcPerPerson(200, 10, 0), 0);
    });
  });
}
