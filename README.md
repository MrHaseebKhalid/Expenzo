# Expenzo

> **Cross-platform personal finance and expense management app built with Flutter, Firebase, and Hive.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Hive](https://img.shields.io/badge/Hive-Local_Storage-F59E0B?style=flat-square)
![Provider](https://img.shields.io/badge/State-Provider-4F46E5?style=flat-square)

---

## Overview

**Expenzo** helps users track daily expenses, manage budgets, monitor financial analytics, and set bill reminders with an offline-first architecture backed by local Hive persistence and Firebase cloud synchronization.

---

## Features

- **Authentication & Security**
  - Email/password sign-up, sign-in, email verification, and password reset (`firebase_auth`)
  - Biometric authentication (`local_auth`), PIN entry (`pinput`), and encrypted local storage (`flutter_secure_storage`)
  - Firebase Auth email action deep linking support
- **Expense & Transaction Management**
  - Add, categorize, filter, and review transactions and expenses
  - Monthly spending comparisons and category breakdowns
- **Budgets & Reminders**
  - Set category budgets and track spending progress
  - Schedule payment/expense reminders with local notifications (`flutter_local_notifications`)
- **Analytics & Visualization**
  - Interactive charts powered by `fl_chart` and `syncfusion_flutter_charts`
  - Dashboard overview with home summary, analytics, and transaction history
- **Offline Persistence, Cloud Sync & Export**
  - Local caching with `hive` / `hive_flutter` and cloud sync via `cloud_firestore` & `firebase_storage`
  - Crash reporting and usage insights via `firebase_crashlytics` and `firebase_analytics`
  - Export financial reports to **PDF** (`pdf`) and **CSV** (`csv`), and share via `share_plus`

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Framework & Language** | Flutter (Dart SDK `^3.9.0`) |
| **State Management** | `provider` (`^6.1.5+1`) |
| **Backend & Cloud** | `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_analytics`, `firebase_crashlytics` |
| **Local Storage & Security** | `hive`, `hive_flutter`, `flutter_secure_storage`, `local_auth` |
| **Charts & UI** | `fl_chart`, `syncfusion_flutter_charts`, `curved_navigation_bar`, `pinput`, `flutter_svg`, `dotted_border` |
| **Utilities & Export** | `flutter_local_notifications`, `pdf`, `csv`, `share_plus`, `path_provider`, `intl` |

---

## Project Structure

```text
lib/
├── main.dart               # App entry point, Hive & Firebase initialization, route setup
├── base/                   # Base utilities, constants, and responsive sizing helpers
├── data/                   # Static/seed expense data definitions
├── models/                 # Domain models (Expense, Budget, Category, Analytics, Reminder, etc.)
├── provider/               # Provider state classes (AuthProvider, AppProvider)
├── repositories/           # Data repository abstractions
├── resources/              # App themes, colors, fonts (Inter), icons, and strings
├── screens/
│   ├── auth/               # App starter, onboarding, sign-in, sign-up, email verification, password reset
│   ├── main_app/           # Home, dashboard, expenses, transactions, budgets, analytics, reminders, profile, settings
│   └── shared/             # Shared UI widgets
├── services/               # Auth, Firebase, Hive, Expense, Budget, Transaction, Reminder, Analytics, User services
├── utils/                  # Named route definitions and app helpers
└── widgets/                # Reusable UI components
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** (with Dart SDK `^3.9.0`)
- **Android Studio / Xcode** (for Android or iOS builds)
- A configured **Firebase** project (Authentication, Cloud Firestore, Storage, Analytics, Crashlytics)

### Installation & Running

1. **Clone the repository:**
   ```bash
   git clone https://github.com/MrHaseebKhalid/expenzo-flutter.git
   cd expenzo-flutter
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Generate Hive adapters (if modifying models):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the app:**
   ```bash
   flutter run
   ```

5. **Run tests:**
   ```bash
   flutter test
   ```

---

## Firebase & Deep Link Setup

- **Android:** Place your Firebase config at `android/app/google-services.json`.
- **iOS:** Place your Firebase config at `ios/Runner/GoogleService-Info.plist`.
- **Deep Linking (Password Reset & Email Verification):** Follow [FIREBASE_DEEP_LINK_SETUP.md](./FIREBASE_DEEP_LINK_SETUP.md) for Android App Links and iOS Universal Links configuration.
- **Security Tip:** Enforce strict Firestore and Storage Security Rules (and enable Firebase App Check) before shipping to production.

---

## Documentation

- [Architecture Overview](./architecture.md)
- [Development Roadmap](./development-roadmap.md)
- [Firebase Deep Link Setup](./FIREBASE_DEEP_LINK_SETUP.md)

---

## Author

Built by [**Haseeb Khalid**](https://github.com/MrHaseebKhalid) · [mrhaseebkhalid.com](https://mrhaseebkhalid.com)
