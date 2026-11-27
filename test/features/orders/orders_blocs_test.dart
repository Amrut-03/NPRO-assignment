import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide Order;
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/core/usecase/usecase.dart';
import 'package:npro_smart_retail/features/orders/domain/entities/order.dart';
import 'package:npro_smart_retail/features/orders/domain/usecases/order_usecases.dart';
import 'package:npro_smart_retail/features/orders/presentation/bloc/checkout_cubit.dart';
import 'package:npro_smart_retail/features/orders/presentation/bloc/orders_bloc.dart';

import '../../helpers/mocks.dart';

void main() {
  final order = Order(
    id: 'abcdefghij',
    userId: 'u1',
    customerName: 'Ravi',
    items: const [
      OrderItem(
        productId: 1,
        title: 'Mascara',
        price: 10,
        quantity: 2,
        thumbnail: '',
      ),
    ],
    totalAmount: 20,
    totalQuantity: 2,
    createdAt: DateTime(2026, 11, 27),
    status: OrderStatus.placed,
  );

  setUpAll(() {
    registerFallbackValue(const PlaceOrderParams(customerName: '', items: []));
    registerFallbackValue(const NoParams());
  });

  group('CheckoutCubit', () {
    late MockPlaceOrder placeOrder;
    late MockLocalNotificationService notifications;

    setUp(() {
      placeOrder = MockPlaceOrder();
      notifications = MockLocalNotificationService();
      when(
        () => notifications.show(
          title: any(named: 'title'),
          body: any(named: 'body'),
          payload: any(named: 'payload'),
        ),
      ).thenAnswer((_) async {});
    });

    blocTest<CheckoutCubit, CheckoutState>(
      'places the order and shows a local notification',
      setUp: () =>
          when(() => placeOrder(any())).thenAnswer((_) async => Right(order)),
      build: () =>
          CheckoutCubit(placeOrder: placeOrder, notifications: notifications),
      act: (cubit) => cubit.placeOrder(customerName: 'Ravi', items: const []),
      expect: () => [
        const CheckoutState(status: CheckoutStatus.submitting),
        CheckoutState(status: CheckoutStatus.success, order: order),
      ],
      verify: (_) => verify(
        () => notifications.show(
          title: 'Order #ABCDEFGH placed',
          body: any(named: 'body'),
          payload: '/orders',
        ),
      ).called(1),
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'emits failure and does not notify when the order fails',
      setUp: () => when(
        () => placeOrder(any()),
      ).thenAnswer((_) async => const Left(FirestoreFailure('No permission'))),
      build: () =>
          CheckoutCubit(placeOrder: placeOrder, notifications: notifications),
      act: (cubit) => cubit.placeOrder(customerName: 'Ravi', items: const []),
      expect: () => const [
        CheckoutState(status: CheckoutStatus.submitting),
        CheckoutState(
          status: CheckoutStatus.failure,
          errorMessage: 'No permission',
        ),
      ],
      verify: (_) => verifyNever(
        () => notifications.show(
          title: any(named: 'title'),
          body: any(named: 'body'),
          payload: any(named: 'payload'),
        ),
      ),
    );
  });

  group('OrdersBloc', () {
    late MockWatchOrders watchOrders;

    setUp(() => watchOrders = MockWatchOrders());

    blocTest<OrdersBloc, OrdersState>(
      'emits live order updates',
      setUp: () => when(() => watchOrders(any())).thenAnswer(
        (_) => Stream.fromIterable([
          const Right(<Order>[]),
          Right([order]),
        ]),
      ),
      build: () => OrdersBloc(watchOrders),
      act: (bloc) => bloc.add(const OrdersSubscriptionRequested()),
      expect: () => [
        const OrdersState(),
        const OrdersState(status: OrdersStatus.success),
        OrdersState(status: OrdersStatus.success, orders: [order]),
      ],
    );

    blocTest<OrdersBloc, OrdersState>(
      'emits failure from the stream',
      setUp: () => when(
        () => watchOrders(any()),
      ).thenAnswer((_) => Stream.value(const Left(FirestoreFailure('Denied')))),
      build: () => OrdersBloc(watchOrders),
      act: (bloc) => bloc.add(const OrdersSubscriptionRequested()),
      expect: () => const [
        OrdersState(),
        OrdersState(status: OrdersStatus.failure, errorMessage: 'Denied'),
      ],
    );
  });
}
