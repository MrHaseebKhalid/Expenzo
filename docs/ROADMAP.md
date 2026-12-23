# Expenzo Roadmap

This is the plan for taking Expenzo from "most screens exist" to a
release-ready app. Each phase ships as its own pull request into `main`, and
every commit inside a phase builds, analyzes clean and passes the tests.

Status legend: ✅ done · 🚧 in progress · ⏳ planned

## Where the app started (Dec 2026)

- All screens existed and the core flows (add expense, set budget, reminders)
  already persisted to Hive through Provider.
- Firebase Authentication worked on Android (email/password + verification).
- Gaps found in the audit:
  - A fresh sign-in looped between onboarding screens and never reached the app.
  - Analytics, expense details, transaction details, budget details and
    account details showed hardcoded sample data.
  - Detail screens received no arguments, so they could not show real records.
  - Settings (currency, date format, notifications) were never saved.
  - Local data was shared between accounts on the same device.
  - Change password, delete account and reminder notifications were missing.
  - A second, unused repository layer and several unused models/packages
    duplicated the real data layer.

## Phase 1 — Architecture & foundations ✅

Goal: a clean, testable core that every later phase builds on.

- Authentication behind an `AuthRepository` interface, with a Firebase
  implementation and an offline implementation used when Firebase is not
  configured (web, desktop and tests).
- Per-user local storage: each account gets its own Hive boxes, existing
  single-user data is migrated to the first account that signs in.
- A `UserSession` that opens and closes the signed-in user's data and reloads
  every provider when the account changes.
- A persisted `SettingsProvider` (currency, date format, onboarding progress,
  notification preferences).
- Typed navigation with route arguments, and a correct sign-in → onboarding →
  app flow with clean back stacks.
- Remove dead code: the unused repository layer, dummy data and unused screens.

## Phase 2 — Connect every screen to live data ✅

- Analytics computed from real expenses and budgets.
- Category expense details, transaction details and budget details driven by
  route arguments and providers.
- Edit and delete expenses (with confirmation and undo), share a transaction.
- Account details from the signed-in account and its data.
- Change password and delete account (with re-authentication).
- Reminders reachable from the profile.

## Phase 3 — UI completion & polish ✅

- Currency and date format applied everywhere money and dates are shown.
- Empty, loading and error states on every list and chart.
- Responsive layouts: no fixed spacers that push buttons off small screens.
- Consistent feedback (snackbars, dialogs) and accurate copy (FAQs, labels).
- App name, launcher label and splash branding.

## Phase 4 — Platform features ✅

- Local notifications for reminders (scheduled, rescheduled and cancelled with
  the reminder).
- Budget alerts when an expense pushes a budget past the chosen threshold.
- Export expenses to CSV and share them.
- Automatic cloud backup of each user's data to Cloud Firestore, restored on
  a new device, and deleted with the account.

## Phase 5 — Quality & release prep ✅

- Unit and widget tests for providers, formatting, session handling,
  notifications, export and cloud sync; CI (format, analyze, test) on every
  pull request.
- Release configuration: application ID `com.mrhaseebkhalid.expenzo`,
  versioning from `pubspec.yaml`, release signing through `key.properties`
  or CI secrets.
- Draft privacy policy and account deletion page for the Play listing.
- `docs/SETUP.md` with every step that needs the owner's own accounts
  (Firebase console, signing key, Play Console).
- A downloadable APK attached to a GitHub Release.

## What's left: publishing

Development is complete. Publishing needs the owner's accounts and keys; the
steps are in [SETUP.md](SETUP.md): create the upload key, host the privacy
policy and deletion page, fill in the Play Console listing and Data safety
form, and run the 14-day closed test.

## Later (post-launch)

- Dark theme (needs the color tokens to move into `ThemeData` extensions).
- Google sign-in (needs the release SHA-1 registered in Firebase).
- Recurring expenses, multiple wallets, receipt photos.
