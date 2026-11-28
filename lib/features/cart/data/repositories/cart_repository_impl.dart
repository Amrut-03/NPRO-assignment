import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/services/error_reporter.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';
import '../datasources/cart_local_data_source.dart';
import '../models/cart_item_model.dart';

class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl({
    required CartLocalDataSource local,
    required ErrorReporter errorReporter,
  }) : _local = local,
       _errorReporter = errorReporter;

  final CartLocalDataSource _local;
  final ErrorReporter _errorReporter;

  @override
  Future<Either<Failure, List<CartItem>>> getItems() => _run(() async {});

  @override
  Future<Either<Failure, List<CartItem>>> addProduct(Product product) =>
      _run(() => _local.addOrIncrement(CartItemModel.fromProduct(product)));

  @override
  Future<Either<Failure, List<CartItem>>> updateQuantity(
    int productId,
    int quantity,
  ) => _run(() => _local.setQuantity(productId, quantity));

  @override
  Future<Either<Failure, List<CartItem>>> removeItem(int productId) =>
      _run(() => _local.remove(productId));

  @override
  Future<Either<Failure, List<CartItem>>> restoreItem(CartItem item) => _run(
    () => _local.addOrIncrement(
      CartItemModel(
        productId: item.productId,
        title: item.title,
        price: item.price,
        thumbnail: item.thumbnail,
        stock: item.stock,
        quantity: item.quantity,
      ),
    ),
  );

  @override
  Future<Either<Failure, Unit>> clear() async {
    try {
      await _local.clear();
      return const Right(unit);
    } on CacheException catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'cart clear');
      return Left(CacheFailure(e.message));
    }
  }

  /// Runs a write, then returns the updated cart so the UI always shows
  /// exactly what is stored.
  Future<Either<Failure, List<CartItem>>> _run(
    Future<void> Function() write,
  ) async {
    try {
      await write();
      final items = await _local.getItems();
      return Right(items.map((m) => m.toEntity()).toList());
    } on CacheException catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'cart');
      return Left(CacheFailure(e.message));
    }
  }
}
