# CASHIER by MZ — Release Versioning

## First planned release

- Product-facing version: **v1.0**
- Flutter / Android build version: **1.0.0+1** (from `pubspec.yaml`)
- Planned Git release tag: `v1.0.0`
- Current development branch: `refactor/firebase-offline-first`

The product-facing label and technical build number intentionally use different formats. The app may display **v1.0**, while Android package metadata remains `1.0.0+1`.

## Release status

**v1.0 is the target first release, not a declaration that the current build is production-ready.**

Do not create or publish the `v1.0.0` Git tag or a public production release until all release gates below pass and the owner approves release:

- [ ] Versioned SQLite migrations are implemented and tested against existing data.
- [ ] Financial values use integer minor units / decimal-safe storage throughout checkout, purchases, payments, refunds and reports.
- [ ] Exchange rates support authorized manual updates and a configured automatic provider, with immutable transaction snapshots.
- [ ] Firebase store membership and manager/staff permissions are enforced by Firestore Security Rules / trusted backend logic.
- [ ] Offline outbox/inbox synchronization is implemented, restart-safe, idempotent and conflict-aware.
- [ ] Core POS, inventory, customers, suppliers, purchases, returns, shifts, expenses and reports pass functional tests.
- [ ] Arabic RTL, English and French flows are reviewed across the app; no mixed-language screens remain.
- [ ] Backup and restore are tested.
- [ ] CI analysis, unit, widget, migration and integration tests pass.
- [ ] APK is installed and tested on a physical Android device; AAB is validated for release.
- [ ] Final release notes and owner approval are recorded.

## Versioning policy

- Bug fixes before/after v1.0: increment patch (for example, v1.0.1).
- Backward-compatible feature additions: increment minor (for example, v1.1.0).
- Breaking changes: increment major (for example, v2.0.0).
- Increment Android build number after each distributable build.
- Keep all pre-release work on the development branch until reviewed and approved for merge.
