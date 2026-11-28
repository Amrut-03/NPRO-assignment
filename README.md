# NPRO Smart Retail

Product and sales management app for a small retail business, built with Flutter.
Shop staff sign in, browse the product catalogue (online or offline), build a cart,
create sales orders for customers and review their order history.

**Download:** the latest release APK is on the [Releases page](https://github.com/Amrut-03/NPRO-assignment/releases/latest).

## Features

| Area | What it does |
| --- | --- |
| Authentication | Register, email/password login, logout, session persistence, form validation, readable Firebase error messages |
| Products | Paginated catalogue from `dummyjson.com`, image / name / price / category, details screen, debounced search, skeleton loading, error and retry states |
| Offline | Products cached in SQLite, cached data shown when offline, automatic refresh on reconnect, no duplicate records |
| Cart | Add products, increase / decrease quantity (stock aware), remove (swipe or stepper), clear, live total |
| Orders | Checkout with customer name, order saved to Firestore, real-time order history, orders placed offline are queued and synced later |
| Firebase | Authentication, Firestore, Crashlytics, Cloud Messaging |
| Extras | Background sync (WorkManager), push notifications (FCM + local notifications), pagination, unit / widget / integration tests, GitHub Actions CI/CD |

## Tech stack

- **Flutter** 3.47 (stable), **Dart** 3.13
- **State management:** `flutter_bloc` (+ `bloc_concurrency` for debounce / droppable events)
- **Dependency injection:** `get_it`
- **Navigation:** `go_router` (auth redirect, `StatefulShellRoute` bottom navigation)
- **Networking:** `dio`
- **Local database:** `sqflite`
- **Functional error handling:** `fpdart` (`Either<Failure, T>`)
- **Firebase:** `firebase_auth`, `cloud_firestore`, `firebase_crashlytics`, `firebase_messaging`
- **Background work:** `workmanager`
- **Testing:** `flutter_test`, `bloc_test`, `mocktail`, `sqflite_common_ffi`, `integration_test`

## Architecture

The app follows **Clean Architecture** with a **feature-first** folder structure.
Each feature has three layers and dependencies only point inwards:

```
presentation  ──►  domain  ◄──  data
(BLoC, pages)     (entities,     (models, data sources,
                   use cases,     repository implementations)
                   repository
                   contracts)
```

- **Domain** is pure Dart: entities, repository interfaces and use cases. It has no
  Flutter, Firebase or HTTP imports.
- **Data** implements the repositories. Data sources throw exceptions, repositories
  catch them and return `Either<Failure, T>`.
- **Presentation** uses BLoCs/Cubits that call use cases and expose immutable states
  (`initial / loading / success / empty / failure`).

```
lib/
├── core/
│   ├── constants/      API endpoints, app constants
│   ├── database/       SQLite schema (AppDatabase)
│   ├── di/             get_it registrations
│   ├── error/          exceptions (data) and failures (domain)
│   ├── network/        dio client, NetworkInfo, ConnectivityCubit
│   ├── router/         go_router setup and route names
│   ├── services/       Crashlytics, local notifications, FCM
│   ├── theme/          Material 3 theme
│   ├── usecase/        UseCase base classes
│   ├── utils/          validators, formatters
│   └── widgets/        reusable widgets (state views, buttons, fields, app shell)
├── features/
│   ├── auth/           login, register, session
│   ├── products/       catalogue, search, details, offline cache, background sync
│   ├── cart/           cart stored in SQLite
│   ├── orders/         checkout, Firestore orders, order history
│   └── profile/        user info, manual sync, diagnostics, logout
├── app.dart            root widget and global BLoC providers
└── main.dart           Firebase init, Crashlytics hooks, DI, background jobs
```

## Local and server data synchronisation

The product catalogue uses an **offline-first repository**
(`ProductRepositoryImpl`). The REST API is the source of truth and SQLite is the
local cache.

| Situation | Behaviour |
| --- | --- |
| Online | Fetch the page from the API, **upsert** it into SQLite, show fresh data |
| Online, API fails (timeout / 5xx) | Fall back to cached rows for the same page |
| Offline | Read the page from SQLite (`LIMIT / OFFSET`, same `id` order as the API) |
| Offline search | SQL `LIKE` on title, category and brand |
| Nothing cached and offline | Clear "no internet" error with retry |

**No duplicates.** The product `id` from the API is the table's `PRIMARY KEY`, and every
write uses `INSERT ... ON CONFLICT REPLACE`. Saving the same product twice updates the
existing row, so duplicates cannot happen.

**Full reconciliation.** `syncAll()` downloads the whole catalogue (`limit=0`) and, in a
single transaction, upserts every product and deletes rows the server no longer returns.
It runs when:

1. the user pulls to refresh,
2. the device comes back online (`ConnectivityCubit` → `ProductsRefreshed`),
3. the user taps **Sync products now** on the Profile screen,
4. the **background job** runs (Android WorkManager, about every hour, only with a network
   connection, even when the app is closed).

The last successful sync time is stored in a `sync_meta` table and shown on the Profile
screen.

**Orders** use Firestore's built-in offline persistence. An order placed offline is
written to Firestore's local cache straight away and uploaded automatically when the
connection returns. Until then it shows a **Pending sync** badge, using the snapshot's
`hasPendingWrites` flag.

**Cart** lives only on the device (SQLite) so it survives restarts and works offline.
It is cleared after checkout and on logout.

## Firestore

### Order document: `orders/{orderId}`

```json
{
  "orderId": "Xy12...",
  "userId": "firebase-auth-uid",
  "customerName": "Ravi Kumar",
  "items": [
    { "productId": 1, "title": "Essence Mascara", "price": 9.99, "quantity": 2, "thumbnail": "...", "lineTotal": 19.98 }
  ],
  "totalQuantity": 2,
  "totalAmount": 19.98,
  "status": "placed",
  "createdAt": "<server timestamp>",
  "clientCreatedAt": "<device timestamp>"
}
```

### Security rules ([`firestore.rules`](firestore.rules))

- Users can only **read** orders where `userId == request.auth.uid`.
- Users can only **create** orders for themselves, with validated fields
  (customer name, non-empty items, positive total, status `placed`).
- Orders cannot be updated or deleted from the app.
- `users/{uid}` (profile and FCM tokens) is readable and writable only by its owner.

The order history query filters on `userId`, matching the rule, and is ordered by
`clientCreatedAt`. That needs the composite index in
[`firestore.indexes.json`](firestore.indexes.json).

## Error handling

- Data sources convert `DioException`, `FirebaseAuthException`, `FirebaseException` and
  `DatabaseException` into typed exceptions.
- Repositories map exceptions to `Failure` types (`NetworkFailure`, `ServerFailure`,
  `CacheFailure`, `AuthFailure`, `FirestoreFailure`, `ValidationFailure`), each with a
  message suitable for the UI.
- Unexpected errors and server errors are reported to **Crashlytics** as non-fatal.
- Uncaught Flutter and platform errors are reported as fatal
  (`FlutterError.onError`, `PlatformDispatcher.instance.onError`).
- Every list screen has loading, success, empty and error states with retry.

## Push notifications

- Notification permission is requested on start; the FCM token is saved to
  `users/{uid}.fcmTokens` after login and removed on logout.
- Foreground messages are shown with `flutter_local_notifications`. Background and
  terminated messages are shown by the system.
- If a message carries `data.route` (e.g. `/orders`), tapping it opens that screen.
- Placing an order shows a local "Order placed" notification.

To test: Firebase console → **Messaging → New campaign → Notification**, target the app,
and optionally add a custom data key `route` = `/orders`.

## Testing

```bash
flutter test                    # unit, bloc, widget and UI flow tests
flutter test --coverage         # with coverage (coverage/lcov.info)
flutter test integration_test   # same UI flow on a connected device / emulator
```

| Layer | Covered by |
| --- | --- |
| Validators, models | `test/core`, `test/features/products/data/product_model_test.dart` |
| SQLite data sources | real SQLite in memory via `sqflite_common_ffi` (duplicate prevention, reconciliation, search, cart limits) |
| Repositories | online, offline, API failure fallback, Firebase error mapping |
| BLoCs / Cubits | `bloc_test`: pagination, debounced search, refresh, cart rules, checkout, orders stream |
| Widgets | loading / error / empty / offline states |
| UI flow | `test/flow`: login validation → wrong password → login → search → details → add to cart → quantity → cart total → checkout validation → order → history |

The UI flow uses in-memory fakes for Firebase and the API (`test/flow/fakes.dart`),
swapped in through `get_it`, so it is fast and reliable in CI.

## CI/CD

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push and pull request:

1. `dart format` check
2. `flutter analyze`
3. `flutter test --coverage` (coverage uploaded as an artifact)
4. On pushes to `main`: build the release APK and upload it as an artifact
5. On `v*` tags: attach the APK to a GitHub Release

## Getting started

### Prerequisites

- Flutter 3.47 (stable)
- A Firebase project (Spark / free plan is enough)
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

### Firebase setup

1. Create a Firebase project and run, from the project root:
   ```bash
   flutterfire configure --platforms=android,ios --android-package-name=com.npro.smartretail --ios-bundle-id=com.npro.smartretail
   ```
   This generates `lib/firebase_options.dart` and `android/app/google-services.json`.
2. In the Firebase console enable **Authentication → Email/Password**.
3. Create a **Cloud Firestore** database.
4. Deploy the rules and index:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```
5. Crashlytics and Cloud Messaging need no extra console setup.

### Run

```bash
flutter pub get
flutter run
```

### Build the APK

```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

## Demo checklist

| Requirement | How to show it |
| --- | --- |
| Session persistence | Log in, kill the app, reopen: you go straight to Products |
| Auth errors | Wrong password, existing email on register, invalid email |
| Offline products | Load products, turn on airplane mode, restart: cached products and offline banner |
| Refresh on reconnect | Turn airplane mode off: "Back online. Refreshing products…" |
| Pagination | Scroll the product list: next page loads near the bottom |
| Cart | Add from details, change quantity, swipe to remove |
| Offline order | Place an order in airplane mode: shows **Pending sync**, syncs when online |
| Own orders only | Second account sees an empty history; rules deny other users' orders |
| Crashlytics | Debug build (`flutter run`): Profile → **Developer tools** → **Send test error** (non-fatal) / **Send test crash**, then reopen the app. These tools are hidden in release builds. |
| Push | Send a test campaign from the Firebase console |

## Git workflow

Work was done on feature branches (`feature/core-setup`, `feature/auth`,
`feature/products`, `feature/cart-orders`, `feature/app-shell-firebase`) and merged
into `main` with `--no-ff` merges, using conventional commit messages.
