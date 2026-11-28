import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/usecases/cart_usecases.dart';

part 'cart_event.dart';
part 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({
    required GetCartItems getCartItems,
    required AddToCart addToCart,
    required UpdateCartQuantity updateQuantity,
    required RemoveFromCart removeFromCart,
    required RestoreCartItem restoreCartItem,
    required ClearCart clearCart,
  }) : _getCartItems = getCartItems,
       _addToCart = addToCart,
       _updateQuantity = updateQuantity,
       _removeFromCart = removeFromCart,
       _restoreCartItem = restoreCartItem,
       _clearCart = clearCart,
       super(const CartState()) {
    // Cart writes must run one after another, otherwise fast taps on "+"
    // could read the same quantity and lose an update.
    on<CartEvent>(_onEvent, transformer: sequential());
  }

  final GetCartItems _getCartItems;
  final AddToCart _addToCart;
  final UpdateCartQuantity _updateQuantity;
  final RemoveFromCart _removeFromCart;
  final RestoreCartItem _restoreCartItem;
  final ClearCart _clearCart;

  Future<void> _onEvent(CartEvent event, Emitter<CartState> emit) async {
    switch (event) {
      case CartStarted():
        if (state.status == CartStatus.initial) {
          emit(state.copyWith(status: CartStatus.loading));
        }
        _apply(emit, await _getCartItems(const NoParams()));
      case CartProductAdded(:final product):
        _apply(
          emit,
          await _addToCart(product),
          message: '${product.title} added to cart',
        );
      case CartItemIncremented(:final item):
        if (!item.canIncrement) {
          emit(
            state.copyWith(errorMessage: 'Only ${item.stock} left in stock.'),
          );
          return;
        }
        _apply(
          emit,
          await _updateQuantity(
            UpdateQuantityParams(
              productId: item.productId,
              quantity: item.quantity + 1,
            ),
          ),
        );
      case CartItemDecremented(:final item):
        _apply(
          emit,
          await _updateQuantity(
            UpdateQuantityParams(
              productId: item.productId,
              quantity: item.quantity - 1,
            ),
          ),
        );
      case CartItemRemoved(:final item):
        _apply(
          emit,
          await _removeFromCart(item.productId),
          message: '${item.title} removed',
          removedItem: item,
        );
      case CartItemRestored(:final item):
        _apply(emit, await _restoreCartItem(item));
      case CartCleared():
        final result = await _clearCart(const NoParams());
        _apply(emit, result.map((_) => const <CartItem>[]));
    }
  }

  void _apply(
    Emitter<CartState> emit,
    Either<Failure, List<CartItem>> result, {
    String? message,
    CartItem? removedItem,
  }) {
    result.match(
      (failure) => emit(
        state.copyWith(
          status: state.status == CartStatus.loading
              ? CartStatus.failure
              : state.status,
          errorMessage: failure.message,
        ),
      ),
      (items) => emit(
        state.copyWith(
          status: CartStatus.ready,
          items: items,
          message: message,
          removedItem: removedItem,
        ),
      ),
    );
  }
}
