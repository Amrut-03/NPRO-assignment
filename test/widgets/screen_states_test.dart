import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/network/connectivity_cubit.dart';
import 'package:npro_smart_retail/core/theme/app_theme.dart';
import 'package:npro_smart_retail/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:npro_smart_retail/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:npro_smart_retail/features/cart/presentation/pages/cart_page.dart';
import 'package:npro_smart_retail/features/products/presentation/bloc/products_bloc.dart';
import 'package:npro_smart_retail/features/products/presentation/pages/products_page.dart';

import '../flow/fakes.dart';

class MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockConnectivityCubit extends MockCubit<ConnectivityStatus>
    implements ConnectivityCubit {}

void main() {
  late MockProductsBloc productsBloc;
  late MockConnectivityCubit connectivity;
  late MockCartBloc cartBloc;
  late MockAuthBloc authBloc;

  setUp(() {
    productsBloc = MockProductsBloc();
    cartBloc = MockCartBloc();
    authBloc = MockAuthBloc();
    when(() => cartBloc.state)
        .thenReturn(const CartState(status: CartStatus.ready));
    when(() => authBloc.state).thenReturn(const AuthState.unknown());
    connectivity = MockConnectivityCubit();
    when(() => connectivity.state).thenReturn(ConnectivityStatus.online);
  });

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<ProductsBloc>.value(value: productsBloc),
      BlocProvider<ConnectivityCubit>.value(value: connectivity),
      BlocProvider<CartBloc>.value(value: cartBloc),
      BlocProvider<AuthBloc>.value(value: authBloc),
    ],
    child: MaterialApp(theme: AppTheme.light, home: child),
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
      await tester.pumpWidget(
        BlocProvider<CartBloc>.value(
          value: cartBloc,
          child: MaterialApp(theme: AppTheme.light, home: const CartPage()),
        ),
      );

      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.byKey(const Key('checkout_button')), findsNothing);
    });
  });
}
