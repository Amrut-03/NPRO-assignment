import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/app.dart';
import 'package:npro_smart_retail/core/database/app_database.dart';
import 'package:npro_smart_retail/core/di/injection.dart';
import 'package:npro_smart_retail/core/network/network_info.dart';
import 'package:npro_smart_retail/core/services/error_reporter.dart';
import 'package:npro_smart_retail/core/services/local_notification_service.dart';
import 'package:npro_smart_retail/core/services/push_notification_service.dart';
import 'package:npro_smart_retail/features/auth/domain/repositories/auth_repository.dart';
import 'package:npro_smart_retail/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:npro_smart_retail/features/orders/domain/repositories/order_repository.dart';
import 'package:npro_smart_retail/features/orders/presentation/widgets/order_card.dart';
import 'package:npro_smart_retail/features/products/domain/repositories/product_repository.dart';
import 'package:sqflite/sqflite.dart';

import 'fakes.dart';

/// End-to-end UI flow shared by the host widget test (`test/`) and the
/// on-device integration test (`integration_test/`).

Future<FakeLocalNotificationService> setUpFakeApp(
  DatabaseFactory databaseFactory,
) async {
  await sl.reset();
  await configureDependencies();

  // Swap Firebase, REST and device services for in-memory fakes. The real
  // data sources are registered lazily, so they are never created.
  final notifications = FakeLocalNotificationService();
  sl
    ..allowReassignment = true
    ..registerLazySingleton<AuthRepository>(FakeAuthRepository.new)
    ..registerLazySingleton<ProductRepository>(FakeProductRepository.new)
    ..registerLazySingleton<OrderRepository>(FakeOrderRepository.new)
    ..registerLazySingleton<NetworkInfo>(FakeNetworkInfo.new)
    ..registerLazySingleton<ErrorReporter>(FakeErrorReporter.new)
    ..registerLazySingleton<LocalNotificationService>(() => notifications)
    ..registerLazySingleton<PushNotificationService>(
      FakePushNotificationService.new,
    )
    ..registerLazySingleton(
      () => AppDatabase(factory: databaseFactory, path: inMemoryDatabasePath),
    );

  sl<AuthBloc>().add(const AuthSubscriptionRequested());
  return notifications;
}

/// Pumps frames until [finder] matches, without waiting for endless
/// animations (spinners, shimmer) to stop like `pumpAndSettle` would.
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxPumps = 100,
}) async {
  for (var i = 0; i < maxPumps; i++) {
    if (finder.evaluate().isNotEmpty) return;
    // Lets real async work (SQLite) complete between frames.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  throw TestFailure('Timed out waiting for $finder');
}

/// Removes snackbars that could cover the next widget to tap.
void clearSnackBars(WidgetTester tester) => tester
    .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
    .removeCurrentSnackBar();

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(TextFormField),
);

Future<void> runSalesFlow(
  WidgetTester tester,
  FakeLocalNotificationService notifications,
) async {
  // Typical phone screen: 390 x 844 logical pixels.
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const App());

  // 1. Login screen and validation.
  await pumpUntilFound(tester, find.text('Welcome back'));
  await tester.tap(find.byKey(const Key('login_submit')));
  await tester.pump();
  expect(find.text('Email is required'), findsOneWidget);
  expect(find.text('Password is required'), findsOneWidget);

  // 2. Wrong password shows the auth error.
  await tester.enterText(_field('login_email'), testEmail);
  await tester.enterText(_field('login_password'), 'wrong-pass');
  await tester.tap(find.byKey(const Key('login_submit')));
  await pumpUntilFound(tester, find.text('Incorrect email or password.'));

  // 3. Correct login opens the product list.
  await tester.enterText(_field('login_password'), testPassword);
  await tester.tap(find.byKey(const Key('login_submit')));
  await pumpUntilFound(tester, find.text('Product 1'));

  // 4. Search narrows the list (after the debounce).
  await tester.enterText(find.byKey(const Key('products_search')), '45');
  await pumpUntilFound(tester, find.text('Product 45'));
  expect(find.text('Product 1'), findsNothing);
  await tester.tap(find.byTooltip('Clear search'));
  await pumpUntilFound(tester, find.text('Product 1'));

  // 5. Product details -> add to cart -> increase quantity.
  clearSnackBars(tester);
  await tester.pump();
  await tester.tap(find.text('Product 1'));
  await pumpUntilFound(tester, find.byKey(const Key('add_to_cart')));
  expect(find.text('Description of product 1'), findsOneWidget);
  await tester.tap(find.byKey(const Key('add_to_cart')));
  await pumpUntilFound(tester, find.byKey(const Key('qty_increment')));
  clearSnackBars(tester);
  await tester.pump();
  await tester.tap(find.byKey(const Key('qty_increment')));
  await pumpUntilFound(
    tester,
    find.byWidgetPredicate(
      (w) => w is Text && w.key == const Key('qty_value') && w.data == '2',
    ),
  );

  // 6. Cart shows 2 x $11.00 = $22.00.
  await tester.tap(find.text('Go to cart'));
  await pumpUntilFound(tester, find.byKey(const Key('cart_total')));
  expect(
    tester.widget<Text>(find.byKey(const Key('cart_total'))).data,
    r'$22.00',
  );

  clearSnackBars(tester);
  await tester.pump();

  // 7. Checkout requires a customer name, then places the order.
  await tester.tap(find.byKey(const Key('checkout_button')));
  await pumpUntilFound(tester, find.byKey(const Key('place_order_button')));
  await tester.tap(find.byKey(const Key('place_order_button')));
  await tester.pump();
  expect(find.text('Customer name is required'), findsOneWidget);

  await tester.enterText(_field('customer_name'), 'Ravi Kumar');
  await tester.tap(find.byKey(const Key('place_order_button')));
  await pumpUntilFound(tester, find.text('Order placed'));
  expect(notifications.shown.single, startsWith('Order #'));

  // 8. Order history shows the new order and the cart is empty again.
  await tester.tap(find.text('View orders'));
  await pumpUntilFound(
    tester,
    find.descendant(
      of: find.byType(OrderCard),
      matching: find.text('Ravi Kumar'),
    ),
  );
  expect(find.text('Order history'), findsOneWidget);

  await tester.tap(find.text('Cart'));
  await pumpUntilFound(tester, find.text('Your cart is empty'));
  // Let route and dialog transitions finish before the test tears down.
  await tester.pump(const Duration(milliseconds: 500));
}
