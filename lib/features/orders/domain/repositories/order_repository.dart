import 'package:fpdart/fpdart.dart' hide Order;

import '../../../../core/error/failures.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../entities/order.dart';

abstract interface class OrderRepository {
  /// Creates a sales order for the signed-in user.
  Future<Either<Failure, Order>> placeOrder({
    required String customerName,
    required List<CartItem> items,
  });

  /// Live list of the signed-in user's orders, newest first.
  Stream<Either<Failure, List<Order>>> watchOrders();
}
