part of 'cart_bloc.dart';

enum CartStatus { initial, loading, ready, failure }

final class CartState extends Equatable {
  const CartState({
    this.status = CartStatus.initial,
    this.items = const [],
    this.message,
    this.errorMessage,
    this.removedItem,
  });

  final CartStatus status;
  final List<CartItem> items;

  /// One-shot info message (e.g. "Added to cart").
  final String? message;
  final String? errorMessage;

  /// One-shot: the line that was just removed, so the UI can offer "Undo".
  final CartItem? removedItem;

  double get totalAmount => items.totalAmount;
  int get totalQuantity => items.totalQuantity;
  bool get isEmpty => items.isEmpty;

  int quantityOf(int productId) {
    for (final item in items) {
      if (item.productId == productId) return item.quantity;
    }
    return 0;
  }

  CartState copyWith({
    CartStatus? status,
    List<CartItem>? items,
    String? message,
    String? errorMessage,
    CartItem? removedItem,
  }) {
    return CartState(
      status: status ?? this.status,
      items: items ?? this.items,
      message: message,
      errorMessage: errorMessage,
      removedItem: removedItem,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    message,
    errorMessage,
    removedItem,
  ];
}
