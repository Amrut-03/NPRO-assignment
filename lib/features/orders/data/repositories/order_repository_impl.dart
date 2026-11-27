import 'package:fpdart/fpdart.dart' hide Order;

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/error_reporter.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_remote_data_source.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl({
    required OrderRemoteDataSource remote,
    required AuthRepository authRepository,
    required NetworkInfo networkInfo,
    required ErrorReporter errorReporter,
    DateTime Function()? clock,
  }) : _remote = remote,
       _authRepository = authRepository,
       _networkInfo = networkInfo,
       _errorReporter = errorReporter,
       _clock = clock ?? DateTime.now;

  final OrderRemoteDataSource _remote;
  final AuthRepository _authRepository;
  final NetworkInfo _networkInfo;
  final ErrorReporter _errorReporter;
  final DateTime Function() _clock;

  @override
  Future<Either<Failure, Order>> placeOrder({
    required String customerName,
    required List<CartItem> items,
  }) async {
    final user = _authRepository.currentUser;
    if (user == null) {
      return const Left(AuthFailure('Please sign in to place an order.'));
    }

    try {
      final online = await _networkInfo.isConnected;
      final order = Order(
        id: _remote.newOrderId(),
        userId: user.uid,
        customerName: customerName,
        items: [
          for (final item in items)
            OrderItem(
              productId: item.productId,
              title: item.title,
              price: item.price,
              quantity: item.quantity,
              thumbnail: item.thumbnail,
            ),
        ],
        totalAmount: items.totalAmount,
        totalQuantity: items.totalQuantity,
        createdAt: _clock(),
        status: OrderStatus.placed,
        isSynced: online,
      );

      await _remote.createOrder(order, waitForServer: online);
      await _errorReporter.log('Order ${order.id} placed (online: $online)');
      return Right(order);
    } on FirestoreException catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'place order');
      return Left(FirestoreFailure(e.message, code: e.code));
    } catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'place order');
      return const Left(UnexpectedFailure('Could not place the order.'));
    }
  }

  @override
  Stream<Either<Failure, List<Order>>> watchOrders() async* {
    final user = _authRepository.currentUser;
    if (user == null) {
      yield const Left(AuthFailure('Please sign in to see your orders.'));
      return;
    }
    try {
      await for (final orders in _remote.watchOrders(user.uid)) {
        yield Right(orders);
      }
    } on FirestoreException catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'watch orders');
      yield Left(FirestoreFailure(e.message, code: e.code));
    } catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'watch orders');
      yield const Left(UnexpectedFailure('Could not load orders.'));
    }
  }
}
