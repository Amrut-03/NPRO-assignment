import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/exceptions.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/features/products/data/models/product_model.dart';
import 'package:npro_smart_retail/features/products/data/repositories/product_repository_impl.dart';

import '../../../fixtures/product_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockProductRemoteDataSource remote;
  late MockProductLocalDataSource local;
  late MockNetworkInfo network;
  late ProductRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    remote = MockProductRemoteDataSource();
    local = MockProductLocalDataSource();
    network = MockNetworkInfo();
    repository = ProductRepositoryImpl(
      remote: remote,
      local: local,
      networkInfo: network,
      errorReporter: silentErrorReporter(),
    );
    when(() => local.upsertProducts(any())).thenAnswer((_) async {});
    when(() => local.setLastSyncedAt(any())).thenAnswer((_) async {});
  });

  ProductsResponseModel response(int skip, int count, {int total = 194}) =>
      ProductsResponseModel(
        products: productModels(skip + 1, count),
        total: total,
        skip: skip,
        limit: count,
      );

  group('getProducts', () {
    test('online: returns API data and caches it', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProducts(limit: 20, skip: 0))
          .thenAnswer((_) async => response(0, 20));

      final result = await repository.getProducts(limit: 20, skip: 0);

      final page = result.getRight().toNullable()!;
      expect(page.products, hasLength(20));
      expect(page.fromCache, isFalse);
      expect(page.hasMore, isTrue);
      verify(() => local.upsertProducts(any())).called(1);
      verify(() => local.setLastSyncedAt(any())).called(1);
    });

    test('offline: serves cached products without calling the API', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => local.getProducts(limit: 20, offset: 0))
          .thenAnswer((_) async => productModels(1, 20));

      final result = await repository.getProducts(limit: 20, skip: 0);

      final page = result.getRight().toNullable()!;
      expect(page.fromCache, isTrue);
      expect(page.products.first.id, 1);
      verifyZeroInteractions(remote);
    });

    test('online but API fails: falls back to the cache', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProducts(limit: 20, skip: 0))
          .thenThrow(const ServerException('down', statusCode: 503));
      when(() => local.getProducts(limit: 20, offset: 0))
          .thenAnswer((_) async => productModels(1, 5));

      final result = await repository.getProducts(limit: 20, skip: 0);

      final page = result.getRight().toNullable()!;
      expect(page.fromCache, isTrue);
      expect(page.hasMore, isFalse);
    });

    test('offline with empty cache returns NetworkFailure', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => local.getProducts(limit: 20, offset: 0))
          .thenAnswer((_) async => []);

      final result = await repository.getProducts(limit: 20, skip: 0);

      expect(result.getLeft().toNullable(), isA<NetworkFailure>());
    });

    test('API error with empty cache surfaces the server failure', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProducts(limit: 20, skip: 0))
          .thenThrow(const ServerException('Not found', statusCode: 404));
      when(() => local.getProducts(limit: 20, offset: 0))
          .thenAnswer((_) async => []);

      final result = await repository.getProducts(limit: 20, skip: 0);

      expect(
        result.getLeft().toNullable(),
        const ServerFailure('Not found', statusCode: 404),
      );
    });

    test('a failing cache write does not break the API response', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProducts(limit: 20, skip: 0))
          .thenAnswer((_) async => response(0, 20));
      when(() => local.upsertProducts(any())).thenThrow(const CacheException());

      final result = await repository.getProducts(limit: 20, skip: 0);

      expect(result.isRight(), isTrue);
    });
  });

  group('searchProducts', () {
    test('offline: searches the local database', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => local.searchProducts(query: 'phone', limit: 20, offset: 0))
          .thenAnswer((_) async => [productModel(3)]);

      final result = await repository.searchProducts(
        query: 'phone',
        limit: 20,
        skip: 0,
      );

      expect(result.getRight().toNullable()!.products.single.id, 3);
    });
  });

  group('getProductById', () {
    test('returns the cached product first', () async {
      when(() => local.getProductById(5))
          .thenAnswer((_) async => productModel(5));

      final result = await repository.getProductById(5);

      expect(result.getRight().toNullable()!.id, 5);
      verifyZeroInteractions(remote);
    });

    test('fetches from API when not cached and online', () async {
      when(() => local.getProductById(5)).thenAnswer((_) async => null);
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProductById(5))
          .thenAnswer((_) async => productModel(5));

      final result = await repository.getProductById(5);

      expect(result.isRight(), isTrue);
      verify(() => local.upsertProducts(any())).called(1);
    });
  });

  group('syncAll', () {
    test('replaces the cache with the full catalogue', () async {
      final all = productModels(1, 194);
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getAllProducts()).thenAnswer((_) async => all);
      when(() => local.replaceAll(all)).thenAnswer((_) async {});

      final result = await repository.syncAll();

      expect(result.getRight().toNullable(), 194);
      verify(() => local.replaceAll(all)).called(1);
      verify(() => local.setLastSyncedAt(any())).called(1);
    });

    test('does nothing while offline', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);

      final result = await repository.syncAll();

      expect(result.getLeft().toNullable(), isA<NetworkFailure>());
      verifyZeroInteractions(remote);
    });
  });
}
