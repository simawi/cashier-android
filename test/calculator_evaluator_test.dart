import 'package:flutter_test/flutter_test.dart';
import 'package:cashier/calculator_evaluator.dart';

void main() {
  group('CalculatorEvaluator', () {
    test('calculates 842 + 5 as 847', () {
      expect(CalculatorEvaluator.format(CalculatorEvaluator.evaluate('842+5')), '847');
    });

    test('respects multiplication precedence', () {
      expect(CalculatorEvaluator.evaluate('2+3×4'), 14);
    });

    test('supports decimals', () {
      expect(CalculatorEvaluator.format(CalculatorEvaluator.evaluate('12.5+0.25')), '12.75');
    });

    test('supports unary negative values', () {
      expect(CalculatorEvaluator.evaluate('-5+8'), 3);
    });

    test('supports grouped expressions', () {
      expect(CalculatorEvaluator.evaluate('(2+3)×4'), 20);
    });

    test('rejects division by zero', () {
      expect(() => CalculatorEvaluator.evaluate('10÷0'), throwsFormatException);
    });

    test('rejects incomplete expressions', () {
      expect(() => CalculatorEvaluator.evaluate('842+'), throwsFormatException);
    });
  });
}
