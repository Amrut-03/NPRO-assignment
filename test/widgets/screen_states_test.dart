import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/network/connectivity_cubit.dart';
import 'package:npro_smart_retail/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:npro_smart_retail/features/cart/presentation/pages/cart_page.dart';
import 'package:npro_smart_retail/features/products/presentation/bloc/products_bloc.dart';
import 'package:npro_smart_retail/features/products/presentation/pages/products_page.dart';

import '../flow/fakes.dart';

class MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class MockConnectivityCubit extends MockCubit<ConnectivityStatus>
    implements ConnectivityCubit {}

void main() {
  late MockProductsBloc productsBloc;
  late MockConnectivityCubit connectivity;

  setUp(() {
    productsBloc = MockProductsBloc();
    connectivity = MockConnectivityCubit();
    when(() => connectivity.state).thenReturn(ConnectivityStatus.online);
  });

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<ProductsBloc>.value(value: productsBloc),
      BlocProvider<ConnectivityCubit>.value(value: connectivity),
    ],
    child: MaterialApp(home: child),
  );

  group('ProductsPage', () {
    testWidgets('shows the skeleton while loading', (tester) async {
      when(() => productsBloc.state)
          .thenReturn(const ProductsState(status: ProductsStatus.loading));

      await tester.pumpWidget(wrap(const ProductsPage()));

      expect(find.byKey(const Key('products_loading')), findsOneWidget);
    });

    testWidgets('shows the error with a retry button', (tester) async {
      when(() => productsBloc.state).thenReturn(
        const ProductsState(
          status: ProductsStatus.failure,
          errorMessage: 'No internet connection. Please check your network.',
        ),
      );

      await tester.pumpWidget(wrap(const ProductsPage()));
      await tester.tap(find.text('Retry'));

      expect(
        find.text('No internet connection. Please check your network.'),
        findsOneWidget,
      );
      verify(() => productsBloc.add(const ProductsSearchChanged(''))).called(1);
    });

    testWidgets('shows the empty state for a search with no results', (
      tester,
    ) async {
      when(() => productsBloc.state).thenReturn(
        const ProductsState(status: ProductsStatus.success, query: 'zzz'),
      );

      await tester.pumpWidget(wrap(const ProductsPage()));

      expect(find.text('No results for "zzz"'), findsOneWidget);
    });

    testWidgets('shows products and the offline banner when offline', (
      tester,
    ) async {
      when(() => connectivity.state).thenReturn(ConnectivityStatus.offline);
      when(() => productsBloc.state).thenReturn(
        ProductsState(
          status: ProductsStatus.success,
          products: [fakeProduct(1), fakeProduct(2)],
          isFromCache: true,
          hasReachedMax: true,
        ),
      );

      await tester.pumpWidget(wrap(const ProductsPage()));

      expect(find.byKey(const Key('offline_banner')), findsOneWidget);
      expect(
        find.text('Showing products saved on this device'),
        findsOneWidget,
      );
      expect(find.text('Product 1'), findsOneWidget);
      expect(find.text('Product 2'), findsOneWidget);
    });
  });

  group('CartPage', () {
    testWidgets('shows the empty cart state', (tester) async {
      final cartBloc = MockCartBloc();
      when(() => cartBloc.state)
          .thenReturn(const CartState(status: CartStatus.ready));

      await tester.pumpWidget(
        BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: const MaterialApp(home: CartPage()),
        ),
      );

      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.byKey(const Key('checkout_button')), findsNothing);
    });
  });
}
