import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide Order;

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/order.dart';
import '../../domain/usecases/order_usecases.dart';

enum OrdersStatus { loading, success, failure }

final class OrdersState extends Equatable {
  const OrdersState({
    this.status = OrdersStatus.loading,
    this.orders = const [],
    this.errorMessage,
  });

  final OrdersStatus status;
  final List<Order> orders;
  final String? errorMessage;

  bool get isEmpty => status == OrdersStatus.success && orders.isEmpty;

  @override
  List<Object?> get props => [status, orders, errorMessage];
}

sealed class OrdersEvent {
  const OrdersEvent();
}

final class OrdersSubscriptionRequested extends OrdersEvent {
  const OrdersSubscriptionRequested();
}

/// Listens to the user's orders in real time.
class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc(this._watchOrders) : super(const OrdersState()) {
    // restartable: a retry cancels the old subscription before listening again.
    on<OrdersSubscriptionRequested>(_onSubscribe, transformer: restartable());
  }

  final WatchOrders _watchOrders;

  Future<void> _onSubscribe(
    OrdersSubscriptionRequested event,
    Emitter<OrdersState> emit,
  ) async {
    emit(const OrdersState());
    await emit.forEach<Either<Failure, List<Order>>>(
      _watchOrders(const NoParams()),
      onData: (result) => result.match(
        (f) => OrdersState(
          status: OrdersStatus.failure,
          orders: state.orders,
          errorMessage: f.message,
        ),
        (orders) => OrdersState(status: OrdersStatus.success, orders: orders),
      ),
    );
  }
}
