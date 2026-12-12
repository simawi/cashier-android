# Money and Currency Model

This document defines the first currency-safe domain primitive for CASHIER by MZ.
It does not claim that the current SQLite sales schema has already been migrated.

## Money representation

- Store money as a signed integer number of minor units.
- Always store the ISO-style three-letter currency code beside the amount.
- Do not add or subtract amounts with different currency codes.
- Multiply a unit price by an integer quantity without converting through binary floating point.
- Do not use display-formatted strings as persisted financial values.

The current model defaults to two minor digits for common currencies, but the
currency precision is explicit in exchange-rate snapshots so currencies with
zero or other minor digits can be represented.

## Immutable exchange-rate snapshots

An `ExchangeRateSnapshot` records:

- Base and quote currency codes.
- Integer-scaled rate and its scale.
- Observation timestamp.
- Source/provider label.
- Minor-unit precision for both currencies.

The rate means quote major units per one base major unit. Conversion rounds to
the nearest target minor unit, with exact halves rounded away from zero.

A transaction must persist the snapshot used at checkout. Updating the current
rate must never rewrite the rate or converted amounts on historical sales,
payments, purchases, expenses, or refunds.

## Integration requirements

Before using this model in live checkout:

1. Add a versioned SQLite migration for currency codes and integer minor-unit
   columns on all financial tables.
2. Back up and migrate existing REAL-valued data using a documented rounding
   policy; never silently reinterpret existing values.
3. Persist the full exchange-rate snapshot on each financial transaction.
4. Update invoice rendering and reports to use stored transaction currency and
   reporting-currency conversion rules.
5. Add repository and migration tests before switching production reads/writes.

## Safety

This primitive is a foundation, not a completed accounting implementation.
It does not fetch exchange rates, choose a provider, perform accounting
classification, or migrate the existing sales schema. Rates must come from a
configured provider or an authorized manager override and must be auditable.
