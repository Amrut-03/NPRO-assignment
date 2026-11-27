import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/exceptions.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/features/auth/domain/entities/app_user.dart';
import 'package:npro_smart_retail/features/cart/domain/entities/cart_item.dart';
import 'package:npro_smart_retail/features/orders/data/repositories/order_repository_impl.dart';
import 'package:npro_smart_retail/features/orders/domain/entities/order.dart';
import 'package:npro_smart_retail/features/orders/domain/usecases/order_usecases.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockOrderRemoteDataSource remote;
  late MockAuthRepository auth;
  late MockNetworkInfo network;
  late OrderRepositoryImpl repository;

  final now = DateTime(2026, 11, 27, 12);
  const user = AppUser(uid: 'user-1', email: 'a@b.com');
  const items = [
    CartItem(
      productId: 1,
      title: 'Mascara',
      price: 9.99,
      thumbnail: '',
      stock: 5,
      quantity: 2,
    ),
    CartItem(
      productId: 2,
      title: 'Lipstick',
      price: 5,
      thumbnail: '',
      stock: 5,
      quantity: 1,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(
      Order(
        id: '',
        userId: '',
        customerName: '',
        items: const [],
        totalAmount: 0,
        totalQuantity: 0,
        createdAt: DateTime(2026),
        status: OrderStatus.placed,
      ),
    );
  });

  setUp(() {
    remote = MockOrderRemoteDataSource();
    auth = MockAuthRepository();
    network = MockNetworkInfo();
    repository = OrderRepositoryImpl(
      remote: remote,
      authRepository: auth,
      networkInfo: network,
      errorReporter: silentErrorReporter(),
      clock: () => now,
    );
    when(() => remote.newOrderId()).thenReturn('order123abc');
    when(() => auth.currentUser).thenReturn(user);
  });

  group('placeOrder', () {
    test('builds the order with all required fields and saves it', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.createOrder(any(), waitForServer: true))
          .thenAnswer((_) async {});

      final result = await repository.placeOrder(
        customerName: 'Ravi',
        items: items,
      );

      final order = result.getRight().toNullable()!;
      expect(order.id, 'order123abc');
      expect(order.userId, 'user-1');
      expect(order.customerName, 'Ravi');
      expect(order.items, hasLength(2));
      expect(order.totalQuantity, 3);
      expect(order.totalAmount, closeTo(24.98, 0.001));
      expect(order.createdAt, now);
      expect(order.status, OrderStatus.placed);
      expect(order.isSynced, isTrue);
    });

    test('offline: queues the write without waiting for the server', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => remote.createOrder(any(), waitForServer: false))
          .thenAnswer((_) async {});

      final result = await repository.placeOrder(
        customerName: 'Ravi',
        items: items,
      );

      expect(result.getRight().toNullable()!.isSynced, isFalse);
      verify(() => remote.createOrder(any(), waitForServer: false)).called(1);
    });

    test('requires a signed-in user', () async {
      when(() => auth.currentUser).thenReturn(null);

      final result = await repository.placeOrder(
        customerName: 'Ravi',
        items: items,
      );

      expect(result.getLeft().toNullable(), isA<AuthFailure>());
      verifyNever(
        () => remote.createOrder(
          any(),
          waitForServer: any(named: 'waitForServer'),
        ),
      );
    });

    test('maps Firestore errors to FirestoreFailure', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.createOrder(any(), waitForServer: true)).thenThrow(
        const FirestoreException('No permission', code: 'permission-denied'),
      );

      final result = await repository.placeOrder(
        customerName: 'Ravi',
        items: items,
      );

      expect(
        result.getLeft().toNullable(),
        const FirestoreFailure('No permission', code: 'permission-denied'),
      );
    });
  });

  group('watchOrders', () {
    test('only listens to the current user\'s orders', () async {
      when(() => remote.watchOrders('user-1'))
          .thenAnswer((_) => Stream.value(const <Order>[]));

      final first = await repository.watchOrders().first;

      expect(first.isRight(), isTrue);
      verify(() => remote.watchOrders('user-1')).called(1);
    });

    test('emits a failure when the stream errors', () async {
      when(() => remote.watchOrders('user-1')).thenAnswer(
        (_) => Stream.error(
          const FirestoreException('Denied', code: 'permission-denied'),
        ),
      );

      final first = await repository.watchOrders().first;

      expect(first.getLeft().toNullable(), isA<FirestoreFailure>());
    });
  });

  group('PlaceOrder use case validation', () {
    late MockOrderRepository orderRepository;

    setUp(() => orderRepository = MockOrderRepository());

    test('rejects a missing customer name', () async {
      final result = await PlaceOrder(orderRepository)(
        const PlaceOrderParams(customerName: ' ', items: items),
      );

      expect(
        result.getLeft().toNullable(),
        const ValidationFailure('Customer name is required'),
      );
      verifyZeroInteractions(orderRepository);
    });

    test('rejects an empty cart', () async {
      final result = await PlaceOrder(orderRepository)(
        const PlaceOrderParams(customerName: 'Ravi', items: []),
      );

      expect(
        result.getLeft().toNullable(),
        const ValidationFailure('Your cart is empty.'),
      );
    });
  });
}
