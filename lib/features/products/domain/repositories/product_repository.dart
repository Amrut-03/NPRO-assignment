import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/product.dart';
import '../entities/product_page.dart';

abstract interface class ProductRepository {
  /// Returns a page of products: from the API when online (and caches it),
  /// otherwise from the local database.
  Future<Either<Failure, ProductPage>> getProducts({
    required int limit,
    required int skip,
  });

  Future<Either<Failure, ProductPage>> searchProducts({
    required String query,
    required int limit,
    required int skip,
  });

  Future<Either<Failure, Product>> getProductById(int id);

  /// Downloads the full catalogue and reconciles the local cache with it.
  /// Returns the number of products stored.
  Future<Either<Failure, int>> syncAll();

  Future<DateTime?> lastSyncedAt();
}
