import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart' hide Order;

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/validators.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';

class PlaceOrder implements UseCase<Order, PlaceOrderParams> {
  const PlaceOrder(this._repository);

  final OrderRepository _repository;

  @override
  Future<Either<Failure, Order>> call(PlaceOrderParams params) async {
    final nameError = Validators.name(
      params.customerName,
      field: 'Customer name',
    );
    if (nameError != null) return Left(ValidationFailure(nameError));
    if (params.items.isEmpty) {
      return const Left(ValidationFailure('Your cart is empty.'));
    }
    return _repository.placeOrder(
      customerName: params.customerName.trim(),
      items: params.items,
    );
  }
}

class PlaceOrderParams extends Equatable {
  const PlaceOrderParams({required this.customerName, required this.items});

  final String customerName;
  final List<CartItem> items;

  @override
  List<Object?> get props => [customerName, items];
}

class WatchOrders
    implements StreamUseCase<Either<Failure, List<Order>>, NoParams> {
  const WatchOrders(this._repository);

  final OrderRepository _repository;

  @override
  Stream<Either<Failure, List<Order>>> call(NoParams params) =>
      _repository.watchOrders();
}
