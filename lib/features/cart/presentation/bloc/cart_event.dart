part of 'cart_bloc.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

final class CartStarted extends CartEvent {
  const CartStarted();
}

final class CartProductAdded extends CartEvent {
  const CartProductAdded(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

final class CartItemIncremented extends CartEvent {
  const CartItemIncremented(this.item);

  final CartItem item;

  @override
  List<Object?> get props => [item];
}

/// Decreasing a quantity of 1 removes the item.
final class CartItemDecremented extends CartEvent {
  const CartItemDecremented(this.item);

  final CartItem item;

  @override
  List<Object?> get props => [item];
}

final class CartItemRemoved extends CartEvent {
  const CartItemRemoved(this.item);

  final CartItem item;

  @override
  List<Object?> get props => [item];
}

/// Undoes a [CartItemRemoved].
final class CartItemRestored extends CartEvent {
  const CartItemRestored(this.item);

  final CartItem item;

  @override
  List<Object?> get props => [item];
}

final class CartCleared extends CartEvent {
  const CartCleared();
}
