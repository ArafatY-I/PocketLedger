# PocketLedger

A personal finance tracking app built with **Flutter** and **Firebase**.

## Features

- **Authentication**: Email/password sign-in, registration, and password reset via Firebase Auth.
- **Dashboard**: Overview of your finances with interactive charts (`fl_chart`).
- **Transactions**: Add, view, edit, and manage income/expense transactions and custom categories.
- **Budgets**: Set and track budgets.
- **Savings Goals**: Create and monitor savings goals.
- **Analytics**: Visual spending and income summaries.
- **CSV Export**: Export transaction data to CSV.
- **Settings & Profile**: Manage preferences and user profile.

## Tech Stack

- **Framework**: Flutter (Dart SDK `^3.14.4`)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Navigation**: GoRouter (`go_router`)
- **Backend**: Firebase Auth & Cloud Firestore
- **Charts**: `fl_chart`
- **Local Storage**: `shared_preferences`

## Getting Started

1. Clone the repository:
   ```bash
   git clone https://github.com/ArafatY-I/PocketLedger.git
   cd PocketLedger/PocketLedger
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app:
   ```bash
   flutter run
   ```

## Build APK

To build a release APK:

```bash
flutter build apk --release
```

The output APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.
