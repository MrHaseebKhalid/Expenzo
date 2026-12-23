# Expenzo Architecture

Expenzo is a Flutter app built **offline-first**: every read and write goes to
on-device storage (Hive), so the app is fully usable without a connection.
Firebase provides authentication and, when configured, cloud backup.

## Layers

```
 Screens (lib/screens)            widgets, layout, user input
      │  context.watch / read
      ▼
 Providers (lib/provider)         ChangeNotifier state + business rules
      │
      ▼
 Services & repositories          storage and backend access
   lib/services/*_service.dart      Hive stores, one per record type
   lib/repositories/*               swappable backends behind interfaces
      │
      ▼
 Hive (device)  ·  Firebase (cloud)
```

Rules that keep the layers clean:

- Screens never touch Hive or Firebase directly; they talk to providers.
- Providers receive their services through constructor parameters (with a
  default), so tests can pass fakes.
- Nothing outside `lib/repositories/` and `lib/services/firebase_service.dart`
  imports a Firebase package.

## Authentication

`AuthRepository` (`lib/repositories/auth_repository.dart`) is the contract for
sign-in, sign-up, verification, password reset and profile updates. It speaks
in `AppUser` and `AuthException`, never in Firebase types.

| Implementation | Used when |
| --- | --- |
| `FirebaseAuthRepository` | Firebase initialized (Android/iOS release builds) |
| `OfflineAuthRepository` | Firebase is not configured for the platform (web, desktop, tests). Accounts live in Hive with salted SHA-256 password hashes. |

`main.dart` picks the implementation from `FirebaseService.initialize()`.

`AuthProvider` exposes the account to the UI. Account changes are serialized
and, before listeners are notified, handed to `UserSession`.

## Per-account data

`HiveService` keeps two scopes:

- **Device scope**: the `users` box (offline accounts).
- **User scope**: `expenses`, `budgets`, `transactions`, `reminders` and
  `user_settings`, opened as `<box>_<uid>` for the signed-in account only.

`UserSession.switchTo(user)` opens the account's boxes and reloads every data
provider on sign-in, and clears them on sign-out, so accounts on the same
device never see each other's records. Data from single-user builds is
migrated once into the first account that signs in.

## Cloud backup

Accounts signed in with Firebase are mirrored to Cloud Firestore under
`users/{uid}/{collection}/{recordId}` (expenses, transactions, budgets,
reminders and one settings record). `firestore.rules` lets a signed-in user
read and write only their own `users/{uid}`.

`CloudSync` (`lib/services/cloud_sync.dart`) does the mirroring through the
`CloudBackupRepository` interface (`FirestoreBackupRepository` in production,
an in-memory fake in tests):

- **Restore**: when a device has no local data for the account, sign-in waits
  up to 10 seconds for the backup and loads it into Hive.
- **Upload**: every provider change is diffed against fingerprints (SHA-1 of
  each record's JSON) of what was last uploaded, and only changed or deleted
  records are written, 3 seconds after the last change. The fingerprints are
  stored in the account's settings box, so edits made offline or while the
  app was closed are uploaded on the next start. Firestore queues writes made
  offline.
- **Sign-out** flushes pending changes and leaves the backup untouched.
  **Account deletion** confirms the password, deletes the backup while the
  account can still write to it, then deletes the account and its local data.

Hive stays the source of truth; the app never reads Firestore except to
restore.

## Notifications

`NotificationService` wraps `flutter_local_notifications` (Android and iOS)
and has a no-op implementation for web, desktop and tests.

- `ReminderNotifications` re-plans every reminder's notification whenever the
  reminders or the notification preferences change: it fires the chosen
  number of days before the due date at the chosen time, or on the due date
  if that moment has passed. Delivery is inexact, so the app needs no
  exact-alarm permission.
- `BudgetAlertService` wraps saving an expense, compares the month's
  spending before and after, and notifies once when a total or category
  budget crosses the chosen threshold (75%, 90% or exceeded).

Notification permission is requested when a reminder is saved or
notifications are switched on, not at first launch.

## State

| Provider | Owns |
| --- | --- |
| `AuthProvider` | signed-in `AppUser`, auth actions, loading/error state |
| `SettingsProvider` | currency, date format, onboarding progress, notification preferences; money/date formatting |
| `ExpenseProvider` | expenses and their transactions, period and category aggregates |
| `BudgetProvider` | monthly budgets and category limits |
| `ReminderProvider` | bill reminders and their status |
| `AppProvider` | selected bottom-navigation tab |

Widgets format amounts with `context.money(amount)` and dates with
`context.date(date)`, which rebuild when the preference changes.

## Navigation

Named routes live in `lib/utils/routes.dart`. Screens that show one record
receive it as a route argument (`Constant.navigateToRoute(context, route,
arguments: record)`). Crossing the auth boundary uses
`Constant.resetToRoute`, so Back never returns to a signed-out screen.

`AppRoutes.enterApp` sends a verified account to the app, or to first-run
onboarding (preferences → budget → welcome) until it is complete.

## Testing

`test/` covers the providers, Hive scoping and migration, settings
persistence, the offline auth backend, spending insights, reminder and budget
notifications, CSV export and cloud sync (against an in-memory backup). CI (`.github/workflows/ci.yml`) runs
`flutter analyze` and `flutter test` on every push and pull request and builds
the APK on `main`.
