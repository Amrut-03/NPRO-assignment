import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/error_reporter.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_local_data_source.dart';
import '../datasources/product_remote_data_source.dart';
import '../models/product_model.dart';

/// Offline-first product repository.
///
/// Sync strategy:
/// 1. Online  -> fetch from the API, upsert into SQLite (keyed by product id,
///    so there are no duplicates) and return the fresh data.
/// 2. API fails (timeout / server error) -> fall back to the cached rows.
/// 3. Offline -> serve cached rows straight away.
/// 4. [syncAll] (pull-to-refresh, reconnect and background job) downloads
///    the whole catalogue and mirrors it locally, which also removes products
///    that were deleted on the server.
class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl({
    required ProductRemoteDataSource remote,
    required ProductLocalDataSource local,
    required NetworkInfo networkInfo,
    required ErrorReporter errorReporter,
  }) : _remote = remote,
       _local = local,
       _networkInfo = networkInfo,
       _errorReporter = errorReporter;

  final ProductRemoteDataSource _remote;
  final ProductLocalDataSource _local;
  final NetworkInfo _networkInfo;
  final ErrorReporter _errorReporter;

  @override
  Future<Either<Failure, ProductPage>> getProducts({
    required int limit,
    required int skip,
  }) => _fetchPage(
    remote: () => _remote.getProducts(limit: limit, skip: skip),
    cache: () => _local.getProducts(limit: limit, offset: skip),
    limit: limit,
    skip: skip,
    isFirstCatalogPage: skip == 0,
  );

  @override
  Future<Either<Failure, ProductPage>> searchProducts({
    required String query,
    required int limit,
    required int skip,
  }) => _fetchPage(
    remote: () =>
        _remote.searchProducts(query: query, limit: limit, skip: skip),
    cache: () =>
        _local.searchProducts(query: query, limit: limit, offset: skip),
    limit: limit,
    skip: skip,
  );

  @override
  Future<Either<Failure, Product>> getProductById(int id) async {
    try {
      final cached = await _local.getProductById(id);
      if (cached != null) return Right(cached.toEntity());

      if (!await _networkInfo.isConnected) {
        return const Left(
          NetworkFailure('This product is not saved offline yet.'),
        );
      }
      final model = await _remote.getProductById(id);
      await _safeCache(() => _local.upsertProducts([model]));
      return Right(model.toEntity());
    } on Exception catch (e, st) {
      return Left(await _mapException(e, st));
    }
  }

  @override
  Future<Either<Failure, int>> syncAll() async {
    if (!await _networkInfo.isConnected) return const Left(NetworkFailure());
    try {
      final products = await _remote.getAllProducts();
      await _local.replaceAll(products);
      await _local.setLastSyncedAt(DateTime.now());
      return Right(products.length);
    } on Exception catch (e, st) {
      return Left(await _mapException(e, st));
    }
  }

  @override
  Future<DateTime?> lastSyncedAt() async {
    try {
      return await _local.getLastSyncedAt();
    } on CacheException {
      return null;
    }
  }

  Future<Either<Failure, ProductPage>> _fetchPage({
    required Future<ProductsResponseModel> Function() remote,
    required Future<List<ProductModel>> Function() cache,
    required int limit,
    required int skip,
    bool isFirstCatalogPage = false,
  }) async {
    Failure? remoteFailure;

    if (await _networkInfo.isConnected) {
      try {
        final response = await remote();
        await _safeCache(() async {
          await _local.upsertProducts(response.products);
          if (isFirstCatalogPage) await _local.setLastSyncedAt(DateTime.now());
        });
        return Right(
          ProductPage(
            products: response.products.map((m) => m.toEntity()).toList(),
            hasMore: response.hasMore,
            fromCache: false,
          ),
        );
      } on Exception catch (e, st) {
        remoteFailure = await _mapException(e, st);
      }
    }

    return _readCache(
      cache,
      limit: limit,
      skip: skip,
      failureIfEmpty: remoteFailure ?? const NetworkFailure(),
    );
  }

  Future<Either<Failure, ProductPage>> _readCache(
    Future<List<ProductModel>> Function() cache, {
    required int limit,
    required int skip,
    required Failure failureIfEmpty,
  }) async {
    try {
      final rows = await cache();
      if (rows.isEmpty && skip == 0) {
        // Nothing cached for the first page: surface the original problem.
        return Left(failureIfEmpty);
      }
      return Right(
        ProductPage(
          products: rows.map((m) => m.toEntity()).toList(),
          hasMore: rows.length == limit,
          fromCache: true,
        ),
      );
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  /// Cache writes must never break a successful network response.
  Future<void> _safeCache(Future<void> Function() write) async {
    try {
      await write();
    } catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'product cache write');
    }
  }

  Future<Failure> _mapException(Exception e, StackTrace st) async {
    switch (e) {
      case NetworkException(:final message):
        return NetworkFailure(message);
      case ServerException(:final message, :final statusCode):
        if (statusCode == null || statusCode >= 500) {
          await _errorReporter.recordError(e, st, reason: 'products api');
        }
        return ServerFailure(message, statusCode: statusCode);
      case CacheException(:final message):
        await _errorReporter.recordError(e, st, reason: 'products cache');
        return CacheFailure(message);
      default:
        await _errorReporter.recordError(e, st, reason: 'products');
        return const UnexpectedFailure();
    }
  }
}
