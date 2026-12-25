# Expenzo

> **Personal expense tracker for Android, built with Flutter, Hive and Firebase.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Hive](https://img.shields.io/badge/Hive-Local_Storage-F59E0B?style=flat-square)
![Provider](https://img.shields.io/badge/State-Provider-4F46E5?style=flat-square)
[![CI](https://github.com/MrHaseebKhalid/Expenzo/actions/workflows/ci.yml/badge.svg)](https://github.com/MrHaseebKhalid/Expenzo/actions/workflows/ci.yml)

---

## Overview

Expenzo helps you record what you spend, set monthly budgets, and see where
your money goes. It works **offline-first**: everything is stored on the
phone with Hive and backed up to your account with Cloud Firestore, so a new
phone or a reinstall picks up where you left off.

**Try it:** download the latest APK from
[Releases](https://github.com/MrHaseebKhalid/Expenzo/releases).

<p align="center">
  <img src="docs/play-store/screenshots/01-overview.png" width="24%" alt="Home: budget, spending and category breakdown">
  <img src="docs/play-store/screenshots/02-add-expense.png" width="24%" alt="Adding an expense">
  <img src="docs/play-store/screenshots/03-budgets.png" width="24%" alt="Budget per category">
  <img src="docs/play-store/screenshots/05-reminders.png" width="24%" alt="Bill reminders">
</p>

---

## Features

- **Accounts**: email/password sign-up with email verification, password
  reset, change password, and in-app account deletion (Firebase
  Authentication).
- **Expenses**: add, edit and delete expenses by category and payment method,
  with Undo, transaction history, filters and sharing.
- **Budgets**: a monthly total and per-category limits, with progress on the
  dashboard and budget alerts when an expense crosses 75%, 90% or 100%. Each
  new month starts with the previous month's budget.
- **Analytics**: six months of spending against budget, monthly and daily
  trends, and insights (top category, highest expense day, change vs last month),
  drawn with `fl_chart`.
- **Reminders**: bill and payment reminders with local notifications at the
  time you choose, up to three days early.
- **Your formats**: six currencies and three date formats, applied
  everywhere.
- **Your data**: automatic cloud backup and restore, CSV export, and
  separate data for each account on a shared phone.

---

## Tech stack

| Area | Packages |
| :--- | :--- |
| Framework | Flutter 3.35, Dart 3.9 |
| State | `provider` |
| Local storage | `hive`, `hive_flutter` |
| Backend | `firebase_auth`, `cloud_firestore`, `firebase_analytics`, `firebase_crashlytics` |
| Notifications | `flutter_local_notifications`, `timezone`, `flutter_timezone` |
| UI | `fl_chart`, `flutter_svg`, `dotted_border` |
| Utilities | `intl`, `crypto`, `share_plus` |

---

## Architecture

Screens talk to providers, providers to services and repositories, and those
to Hive and Firebase. Authentication and cloud backup sit behind interfaces,
with offline and in-memory implementations for web, desktop and tests.

```text
lib/
├── main.dart          # Start-up: Hive, Firebase, providers, session wiring
├── base/              # Navigation helpers and responsive sizing
├── models/            # Domain models and Hive adapters
├── provider/          # ChangeNotifier state (auth, expenses, budgets, reminders, settings)
├── repositories/      # Auth and cloud backup interfaces + Firebase/offline implementations
├── resources/         # Colors, fonts, icons, strings, themes
├── screens/           # Auth/onboarding, main app tabs, details and settings screens
├── services/          # Hive stores, user session, cloud sync, notifications, export
├── utils/             # Routes, validators, logging
└── widgets/           # Reusable UI components
```

Read more in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

---

## Getting started

```bash
git clone https://github.com/MrHaseebKhalid/Expenzo.git
cd Expenzo
flutter pub get
flutter run
```

Run the checks that CI runs:

```bash
flutter analyze
flutter test
```

End-to-end tests run the app on a connected phone or emulator. The second
one creates a throwaway account in Firebase and deletes it afterwards:

```bash
flutter test integration_test/app_flow_test.dart
flutter test integration_test/firebase_signup_test.dart
```

Release signing, Firebase and Google Play steps are in
[docs/SETUP.md](docs/SETUP.md).

---

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Setup & release guide](docs/SETUP.md)
- [Google Play listing](docs/play-store/LISTING.md)
- [Privacy policy](docs/privacy-policy.md)

---

## Author

Built by [**Haseeb Khalid**](https://github.com/MrHaseebKhalid) · [mrhaseebkhalid.com](https://mrhaseebkhalid.com)

Designed and directed by Haseeb, with code written in collaboration with
[Claude](https://claude.com/claude-code) by Anthropic.
