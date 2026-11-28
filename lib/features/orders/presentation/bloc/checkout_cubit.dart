import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/usecases/order_usecases.dart';

enum CheckoutStatus { idle, submitting, success, failure }

final class CheckoutState extends Equatable {
  const CheckoutState({
    this.status = CheckoutStatus.idle,
    this.order,
    this.errorMessage,
  });

  final CheckoutStatus status;
  final Order? order;
  final String? errorMessage;

  bool get isSubmitting => status == CheckoutStatus.submitting;

  @override
  List<Object?> get props => [status, order, errorMessage];
}

class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit({
    required PlaceOrder placeOrder,
    required LocalNotificationService notifications,
  }) : _placeOrder = placeOrder,
       _notifications = notifications,
       super(const CheckoutState());

  final PlaceOrder _placeOrder;
  final LocalNotificationService _notifications;

  Future<void> placeOrder({
    required String customerName,
    required List<CartItem> items,
  }) async {
    if (state.isSubmitting) return;
    emit(const CheckoutState(status: CheckoutStatus.submitting));

    final result = await _placeOrder(
      PlaceOrderParams(customerName: customerName, items: items),
    );

    await result.match(
      (failure) async => emit(
        CheckoutState(
          status: CheckoutStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (order) async {
        await _notifications.show(
          title: 'Order #${order.shortId} placed',
          body:
              '${order.customerName} • '
              '${Formatters.itemCount(order.totalQuantity)} • '
              '${Formatters.currency(order.totalAmount)}'
              '${order.isSynced ? '' : ' • will sync when online'}',
          payload: Routes.orders,
        );
        emit(CheckoutState(status: CheckoutStatus.success, order: order));
      },
    );
  }
}
