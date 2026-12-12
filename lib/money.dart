/// Currency-safe monetary values represented as integer minor units.
///
/// The currency code is mandatory. Values in different currencies must never
/// be added together without an explicit conversion.
class Money {
  const Money({
    required this.minorUnits,
    required this.currencyCode,
  }) : assert(currencyCode.length == 3);

  final int minorUnits;
  final String currencyCode;

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money(
      minorUnits: minorUnits + other.minorUnits,
      currencyCode: currencyCode,
    );
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money(
      minorUnits: minorUnits - other.minorUnits,
      currencyCode: currencyCode,
    );
  }

  Money multipliedBy(int quantity) => Money(
        minorUnits: minorUnits * quantity,
        currencyCode: currencyCode,
      );

  void _requireSameCurrency(Money other) {
    if (currencyCode != other.currencyCode) {
      throw ArgumentError(
        'Cannot combine $currencyCode with ${other.currencyCode}. '
        'Convert explicitly using an exchange-rate snapshot.',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currencyCode == currencyCode;

  @override
  int get hashCode => Object.hash(minorUnits, currencyCode);

  @override
  String toString() => '$minorUnits $currencyCode';
}

/// Immutable, auditable exchange-rate snapshot.
///
/// [rateScaled] is the number of quote major units per one base major unit,
/// multiplied by [rateScale]. Keeping the rate as an integer avoids storing
/// binary floating-point values in financial records.
class ExchangeRateSnapshot {
  const ExchangeRateSnapshot({
    required this.baseCurrency,
    required this.quoteCurrency,
    required this.rateScaled,
    required this.observedAt,
    required this.source,
    this.rateScale = 100000000,
    this.baseMinorDigits = 2,
    this.quoteMinorDigits = 2,
  })  : assert(baseCurrency.length == 3),
        assert(quoteCurrency.length == 3),
        assert(rateScaled > 0),
        assert(rateScale > 0),
        assert(baseMinorDigits >= 0 && baseMinorDigits <= 6),
        assert(quoteMinorDigits >= 0 && quoteMinorDigits <= 6);

  final String baseCurrency;
  final String quoteCurrency;
  final int rateScaled;
  final int rateScale;
  final DateTime observedAt;
  final String source;
  final int baseMinorDigits;
  final int quoteMinorDigits;

  Money convert(Money amount) {
    if (amount.currencyCode != baseCurrency) {
      throw ArgumentError(
        'Expected $baseCurrency but received ${amount.currencyCode}.',
      );
    }

    final numerator = amount.minorUnits *
        rateScaled *
        _pow10(quoteMinorDigits);
    final denominator = rateScale * _pow10(baseMinorDigits);

    // Round to the nearest minor unit, with halves rounded away from zero.
    final absolute = numerator.abs();
    final rounded = (absolute + denominator ~/ 2) ~/ denominator;
    return Money(
      minorUnits: numerator < 0 ? -rounded : rounded,
      currencyCode: quoteCurrency,
    );
  }

  static int _pow10(int exponent) {
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= 10;
    }
    return value;
  }
}
