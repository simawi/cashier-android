# CASHIER by MZ — Engineering Refactor Plan

## Approved architecture
- Firebase Authentication: email/password, verified-email gate, password reset.
- Cloud Firestore: cloud source for store, membership, catalog, inventory movements, sales, payments, shifts, expenses, exchange-rate history and sync metadata.
- SQLite: local-first operational database and durable outbox for offline work.
- Supabase: excluded from the application architecture.

## Non-negotiable invariants
1. Every business record is scoped by storeId; membership and roles are enforced by trusted security rules / server-side validation, never by local SQLite alone.
2. Every sale has a client-generated immutable operationId/idempotency key. Retrying an upload must not create a second sale.
3. A local sale, its lines, payment allocations, stock movements and outbox event commit in one SQLite transaction.
4. Monetary values use integer minor units or a decimal-safe representation; currency code and exchange-rate snapshot are stored on every financial transaction.
5. Historical invoices retain their original exchange-rate snapshot; changing today's rate never rewrites prior transactions.
6. Inventory is a ledger of movements; cached on-hand quantities are derived/maintained transactionally and reconciled during sync.
7. Conflicts are explicit and auditable. Never silently overwrite stock or financial records with last-write-wins.
8. Sync is resumable, observable, retryable with backoff, and safe after process death or device restart.

## Phases
### Phase 0 — Baseline and safety
- Inventory all screens, models, database tables, dependencies, Android resources and workflows.
- Record current release/build state and establish test fixtures.
- Preserve current main branch; perform refactor on this branch.
- Add migration/backup strategy before changing persisted schema.

### Phase 1 — Stabilize current defects
- Fix calculator parser and add unit tests for arithmetic precedence, decimals, parentheses, invalid input and divide-by-zero.
- Fix immediate UI state propagation for product CRUD, language and currency changes.
- Add email verification flow: send verification email after account creation, refresh user state, block protected app access until emailVerified; provide resend and sign-out actions.
- Enforce manager/staff roles through store membership, not device-local user list.
- Fix adaptive launcher icon resources and verify foreground/background layers.
- Remove obsolete/demo screens and route licenses only from About.

### Phase 2 — Domain and app architecture
- Split monolithic main.dart into app/core/features/data layers.
- Introduce typed domain models, repositories, validation and dependency boundaries.
- Add automated tests for core business rules and widget flows.

### Phase 3 — Local-first data layer
- Define versioned SQLite schema and migrations.
- Add repositories and transaction boundaries for products, sales, sale lines, payments, stock ledger, customers, suppliers, purchases, expenses, shifts and exchange rates.
- Implement durable sync outbox/inbox and tombstones for deletes.
- Add export/backup and restore validation.

### Phase 4 — Firebase security and cloud model
- Define store, member, role and device documents.
- Implement Firestore security rules denying cross-store access and preventing clients from granting themselves manager roles.
- Provision the first store owner through a controlled onboarding path; never infer "first manager" from an empty local database.
- Validate high-risk operations with trusted backend logic where needed.

### Phase 5 — Offline synchronization
- Push idempotent outbox events; pull changes by cursor/version.
- Retry transient failures with exponential backoff.
- Resolve catalog edits by explicit version policy; reconcile inventory using append-only movement events.
- Surface unresolved conflicts and sync status to the manager.

### Phase 6 — Currency and accounting
- Support SDG, USD, EUR, SAR, AED, EGP and GBP.
- Support manager-entered rates and optional automatic provider rates, with provider, timestamp and manual override audit.
- Store currency and immutable rate snapshot on each sale/payment/purchase/expense.
- Aggregate reports only after conversion into a selected base currency.
- Separate revenue, cost of goods sold, gross profit, expenses and net profit.

### Phase 7 — POS capabilities
- Barcode, categories, variants/units, discounts, taxes, split payments, returns/refunds, receipts, customers, suppliers, purchases, stock counts and low-stock alerts.
- Cash shifts, opening float, cash movements, closing count and variance.

### Phase 8 — Quality gates and release
- Unit, widget, migration, repository, sync, security-rule and end-to-end tests.
- Test airplane-mode sales, app termination, restart, duplicate retries, multi-device conflicts and backup restore.
- Build APK/AAB only after CI quality gates pass; test on a physical Android device before release.

## Acceptance criteria
- No sale is lost on app restart while offline.
- No sale is duplicated by retries.
- All financial documents preserve their original currency and rate snapshot.
- User cannot access a store without valid membership and role.
- UI updates immediately after successful local writes.
- CI reports passing analysis and automated tests; release build installs and launches on a physical device.
