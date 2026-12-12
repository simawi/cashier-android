import 'package:flutter_test/flutter_test.dart';
import 'package:cashier/money.dart';

void main() {
  group('Money', () {
    test('adds and subtracts only values in the same currency', () {
      const a = Money(minorUnits: 1250, currencyCode: 'SDG');
      const b = Money(minorUnits: 250, currencyCode: 'SDG');

      expect(a + b, const Money(minorUnits: 1500, currencyCode: 'SDG'));
      expect(a - b, const Money(minorUnits: 1000, currencyCode: 'SDG'));
    });

    test('rejects arithmetic across different currencies', () {
      const sdg = Money(minorUnits: 1000, currencyCode: 'SDG');
      const usd = Money(minorUnits: 100, currencyCode: 'USD');

      expect(() => sdg + usd, throwsArgumentError);
      expect(() => sdg - usd, throwsArgumentError);
    });

    test('multiplies integer quantities without floating point', () {
      const price = Money(minorUnits: 199, currencyCode: 'USD');
      expect(
        price.multipliedBy(3),
        const Money(minorUnits: 597, currencyCode: 'USD'),
      );
    });

    test('compares by value and currency', () {
      expect(
        const Money(minorUnits: 100, currencyCode: 'EUR'),
        const Money(minorUnits: 100, currencyCode: 'EUR'),
      );
      expect(
        const Money(minorUnits: 100, currencyCode: 'EUR'),
        isNot(const Money(minorUnits: 100, currencyCode: 'USD')),
      );
    });
  });

  group('ExchangeRateSnapshot', () {
    test('converts major units using an integer rate snapshot', () {
      const rate = ExchangeRateSnapshot(
        baseCurrency: 'USD',
        quoteCurrency: 'SDG',
        rateScaled: 600000000000,
        observedAt: DateTime.utc(2026, 12, 12),
        source: 'manager_manual',
      );

      expect(
        rate.convert(const Money(minorUnits: 250, currencyCode: 'USD')),
        const Money(minorUnits: 1500000, currencyCode: 'SDG'),
      );
    });

    test('rounds to the nearest target minor unit', () {
      const rate = ExchangeRateSnapshot(
        baseCurrency: 'USD',
        quoteCurrency: 'EUR',
        rateScaled: 125000000,
        observedAt: DateTime.utc(2026, 12, 12),
        source: 'test',
      );

      expect(
        rate.convert(const Money(minorUnits: 101, currencyCode: 'USD')),
        const Money(minorUnits: 126, currencyCode: 'EUR'),
      );
    });

    test('supports currencies with different minor-unit precision', () {
      const rate = ExchangeRateSnapshot(
        baseCurrency: 'USD',
        quoteCurrency: 'JPY',
        rateScaled: 15000000000,
        observedAt: DateTime.utc(2026, 12, 12),
        source: 'test',
        baseMinorDigits: 2,
        quoteMinorDigits: 0,
      );

      expect(
        rate.convert(const Money(minorUnits: 100, currencyCode: 'USD')),
        const Money(minorUnits: 150, currencyCode: 'JPY'),
      );
    });

    test('rejects an amount in the wrong base currency', () {
      const rate = ExchangeRateSnapshot(
        baseCurrency: 'USD',
        quoteCurrency: 'SDG',
        rateScaled: 600000000000,
        observedAt: DateTime.utc(2026, 12, 12),
        source: 'test',
      );

      expect(
        () => rate.convert(const Money(minorUnits: 100, currencyCode: 'EUR')),
        throwsArgumentError,
      );
    });

    test('preserves negative amounts when rounding', () {
      const rate = ExchangeRateSnapshot(
        baseCurrency: 'USD',
        quoteCurrency: 'EUR',
        rateScaled: 125000000,
        observedAt: DateTime.utc(2026, 12, 12),
        source: 'test',
      );

      expect(
        rate.convert(const Money(minorUnits: -101, currencyCode: 'USD')),
        const Money(minorUnits: -126, currencyCode: 'EUR'),
      );
    });
  });
}
