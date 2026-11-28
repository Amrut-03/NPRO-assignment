import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/features/cart/domain/entities/cart_item.dart';
import 'package:npro_smart_retail/features/cart/domain/usecases/cart_usecases.dart';
import 'package:npro_smart_retail/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:npro_smart_retail/features/products/domain/entities/product.dart';

import '../../fixtures/product_fixtures.dart';
import '../../helpers/mocks.dart';

void main() {
  late MockCartRepository repository;

  CartItem item(int id, int quantity, {int stock = 20}) => CartItem(
    productId: id,
    title: 'Product $id',
    price: 10,
    thumbnail: '',
    stock: stock,
    quantity: quantity,
  );

  setUpAll(() => registerFallbackValue(product(0)));

  setUp(() => repository = MockCartRepository());

  CartBloc build() => CartBloc(
    getCartItems: GetCartItems(repository),
    addToCart: AddToCart(repository),
    updateQuantity: UpdateCartQuantity(repository),
    removeFromCart: RemoveFromCart(repository),
    restoreCartItem: RestoreCartItem(repository),
    clearCart: ClearCart(repository),
  );

  test('totals are calculated from line items', () {
    final items = [item(1, 2), item(2, 3)];
    expect(items.totalAmount, 50);
    expect(items.totalQuantity, 5);
  });

  blocTest<CartBloc, CartState>(
    'loads stored items on start',
    setUp: () =>
        when(() => repository.getItems())
            .thenAnswer((_) async => Right([item(1, 2)])),
    build: build,
    act: (bloc) => bloc.add(const CartStarted()),
    expect: () => [
      const CartState(status: CartStatus.loading),
      CartState(status: CartStatus.ready, items: [item(1, 2)]),
    ],
  );

  blocTest<CartBloc, CartState>(
    'adds a product and shows a confirmation message',
    setUp: () =>
        when(() => repository.addProduct(any()))
            .thenAnswer((_) async => Right([item(1, 1)])),
    build: build,
    act: (bloc) => bloc.add(CartProductAdded(product(1))),
    expect: () => [
      CartState(
        status: CartStatus.ready,
        items: [item(1, 1)],
        message: 'Product 1 added to cart',
      ),
    ],
  );

  blocTest<CartBloc, CartState>(
    'does not add an out-of-stock product',
    build: build,
    act: (bloc) => bloc.add(
      const CartProductAdded(
        Product(
          id: 9,
          title: 'Gone',
          description: '',
          category: '',
          price: 1,
          discountPercentage: 0,
          rating: 0,
          stock: 0,
          thumbnail: '',
          images: [],
        ),
      ),
    ),
    expect: () => const [
      CartState(errorMessage: 'This product is out of stock.'),
    ],
    verify: (_) => verifyNever(() => repository.addProduct(any())),
  );

  blocTest<CartBloc, CartState>(
    'increment and decrement update the quantity',
    setUp: () {
      when(() => repository.updateQuantity(1, 3))
          .thenAnswer((_) async => Right([item(1, 3)]));
      when(() => repository.updateQuantity(1, 1))
          .thenAnswer((_) async => Right([item(1, 1)]));
    },
    build: build,
    seed: () => CartState(status: CartStatus.ready, items: [item(1, 2)]),
    act: (bloc) => bloc
      ..add(CartItemIncremented(item(1, 2)))
      ..add(CartItemDecremented(item(1, 2))),
    expect: () => [
      CartState(status: CartStatus.ready, items: [item(1, 3)]),
      CartState(status: CartStatus.ready, items: [item(1, 1)]),
    ],
  );

  blocTest<CartBloc, CartState>(
    'blocks increment beyond available stock',
    build: build,
    seed: () =>
        CartState(status: CartStatus.ready, items: [item(1, 2, stock: 2)]),
    act: (bloc) => bloc.add(CartItemIncremented(item(1, 2, stock: 2))),
    expect: () => [
      CartState(
        status: CartStatus.ready,
        items: [item(1, 2, stock: 2)],
        errorMessage: 'Only 2 left in stock.',
      ),
    ],
  );

  blocTest<CartBloc, CartState>(
    'removes an item and clears the cart',
    setUp: () {
      when(() => repository.removeItem(1))
          .thenAnswer((_) async => Right([item(2, 1)]));
      when(() => repository.clear()).thenAnswer((_) async => const Right(unit));
    },
    build: build,
    seed: () =>
        CartState(status: CartStatus.ready, items: [item(1, 1), item(2, 1)]),
    act: (bloc) => bloc
      ..add(CartItemRemoved(item(1, 1)))
      ..add(const CartCleared()),
    expect: () => [
      CartState(
        status: CartStatus.ready,
        items: [item(2, 1)],
        message: 'Product 1 removed',
        removedItem: item(1, 1),
      ),
      const CartState(status: CartStatus.ready),
    ],
  );

  blocTest<CartBloc, CartState>(
    'undo puts a removed line back with its quantity',
    setUp: () {
      when(() => repository.removeItem(1))
          .thenAnswer((_) async => Right([item(2, 1)]));
      when(() => repository.restoreItem(item(1, 3)))
          .thenAnswer((_) async => Right([item(2, 1), item(1, 3)]));
    },
    build: build,
    seed: () =>
        CartState(status: CartStatus.ready, items: [item(1, 3), item(2, 1)]),
    act: (bloc) => bloc
      ..add(CartItemRemoved(item(1, 3)))
      ..add(CartItemRestored(item(1, 3))),
    expect: () => [
      CartState(
        status: CartStatus.ready,
        items: [item(2, 1)],
        message: 'Product 1 removed',
        removedItem: item(1, 3),
      ),
      CartState(status: CartStatus.ready, items: [item(2, 1), item(1, 3)]),
    ],
    verify: (_) => verify(() => repository.restoreItem(item(1, 3))).called(1),
  );

  blocTest<CartBloc, CartState>(
    'shows storage errors without losing the current items',
    setUp: () =>
        when(() => repository.removeItem(1))
            .thenAnswer((_) async => const Left(CacheFailure('disk full'))),
    build: build,
    seed: () => CartState(status: CartStatus.ready, items: [item(1, 1)]),
    act: (bloc) => bloc.add(CartItemRemoved(item(1, 1))),
    expect: () => [
      CartState(
        status: CartStatus.ready,
        items: [item(1, 1)],
        errorMessage: 'disk full',
      ),
    ],
  );
}
