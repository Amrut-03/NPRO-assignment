import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/core/usecase/usecase.dart';
import 'package:npro_smart_retail/features/products/domain/entities/product_page.dart';
import 'package:npro_smart_retail/features/products/domain/usecases/product_usecases.dart';
import 'package:npro_smart_retail/features/products/presentation/bloc/products_bloc.dart';

import '../../../fixtures/product_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockSearchProducts searchProducts;
  late MockSyncProducts syncProducts;

  setUpAll(() {
    registerFallbackValue(const SearchParams(query: ''));
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    searchProducts = MockSearchProducts();
    syncProducts = MockSyncProducts();
    when(() => syncProducts(any())).thenAnswer((_) async => const Right(0));
  });

  ProductsBloc build() => ProductsBloc(
    searchProducts: searchProducts,
    syncProducts: syncProducts,
    pageSize: 2,
    debounce: Duration.zero,
  );

  void stubPage(SearchParams params, ProductPage page) =>
      when(() => searchProducts(params)).thenAnswer((_) async => Right(page));

  final page1 = ProductPage(
    products: products(1, 2),
    hasMore: true,
    fromCache: false,
  );
  final page2 = ProductPage(
    products: products(3, 1),
    hasMore: false,
    fromCache: false,
  );

  blocTest<ProductsBloc, ProductsState>(
    'loads the first page',
    setUp: () => stubPage(const SearchParams(query: '', limit: 2), page1),
    build: build,
    act: (bloc) => bloc.add(const ProductsStarted()),
    expect: () => [
      const ProductsState(status: ProductsStatus.loading),
      ProductsState(status: ProductsStatus.success, products: products(1, 2)),
    ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'appends the next page and stops at the end (pagination)',
    setUp: () =>
        stubPage(const SearchParams(query: '', limit: 2, skip: 2), page2),
    build: build,
    seed: () =>
        ProductsState(status: ProductsStatus.success, products: products(1, 2)),
    act: (bloc) => bloc.add(const ProductsNextPageRequested()),
    expect: () => [
      ProductsState(
        status: ProductsStatus.success,
        products: products(1, 2),
        isLoadingMore: true,
      ),
      ProductsState(
        status: ProductsStatus.success,
        products: products(1, 3),
        hasReachedMax: true,
      ),
    ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'ignores next page requests once everything is loaded',
    build: build,
    seed: () => ProductsState(
      status: ProductsStatus.success,
      products: products(1, 3),
      hasReachedMax: true,
    ),
    act: (bloc) => bloc.add(const ProductsNextPageRequested()),
    expect: () => const <ProductsState>[],
  );

  blocTest<ProductsBloc, ProductsState>(
    'search resets the list and shows the empty state when nothing matches',
    setUp: () => stubPage(
      const SearchParams(query: 'xyz', limit: 2),
      const ProductPage(products: [], hasMore: false, fromCache: false),
    ),
    build: build,
    act: (bloc) => bloc.add(const ProductsSearchChanged('  xyz ')),
    wait: const Duration(milliseconds: 10),
    expect: () => const [
      ProductsState(status: ProductsStatus.loading, query: 'xyz'),
      ProductsState(
        status: ProductsStatus.success,
        query: 'xyz',
        hasReachedMax: true,
      ),
    ],
    verify: (bloc) => expect(bloc.state.isEmpty, isTrue),
  );

  blocTest<ProductsBloc, ProductsState>(
    'emits failure with message when loading fails',
    setUp: () =>
        when(() => searchProducts(any()))
            .thenAnswer((_) async => const Left(NetworkFailure())),
    build: build,
    act: (bloc) => bloc.add(const ProductsStarted()),
    expect: () => [
      const ProductsState(status: ProductsStatus.loading),
      const ProductsState(
        status: ProductsStatus.failure,
        errorMessage: 'No internet connection. Please check your network.',
      ),
    ],
  );

  blocTest<ProductsBloc, ProductsState>(
    'only the latest search is executed while typing (debounce)',
    setUp: () => when(() => searchProducts(any())).thenAnswer(
      (_) async => const Right(
        ProductPage(products: [], hasMore: false, fromCache: false),
      ),
    ),
    build: () => ProductsBloc(
      searchProducts: searchProducts,
      syncProducts: syncProducts,
      pageSize: 2,
      debounce: const Duration(milliseconds: 50),
    ),
    act: (bloc) async {
      bloc
        ..add(const ProductsSearchChanged('p'))
        ..add(const ProductsSearchChanged('ph'))
        ..add(const ProductsSearchChanged('phone'));
    },
    wait: const Duration(milliseconds: 200),
    verify: (_) {
      verify(() => searchProducts(const SearchParams(query: 'phone', limit: 2)))
          .called(1);
      verifyNever(
        () => searchProducts(const SearchParams(query: 'p', limit: 2)),
      );
    },
  );

  blocTest<ProductsBloc, ProductsState>(
    'refresh syncs the catalogue then reloads, keeping items visible',
    setUp: () => stubPage(const SearchParams(query: '', limit: 2), page1),
    build: build,
    seed: () =>
        ProductsState(status: ProductsStatus.success, products: products(1, 1)),
    act: (bloc) => bloc.add(const ProductsRefreshed()),
    expect: () => [
      ProductsState(status: ProductsStatus.success, products: products(1, 2)),
    ],
    verify: (_) => verify(() => syncProducts(const NoParams())).called(1),
  );
}
