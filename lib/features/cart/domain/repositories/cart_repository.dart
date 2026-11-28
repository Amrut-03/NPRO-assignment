import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/cart_item.dart';

abstract interface class CartRepository {
  Future<Either<Failure, List<CartItem>>> getItems();

  /// Adds the product, or increases its quantity if already in the cart.
  Future<Either<Failure, List<CartItem>>> addProduct(Product product);

  /// Sets an exact quantity. A quantity of 0 removes the item.
  Future<Either<Failure, List<CartItem>>> updateQuantity(
    int productId,
    int quantity,
  );

  Future<Either<Failure, List<CartItem>>> removeItem(int productId);

  /// Puts a removed line back with its quantity (used by "Undo").
  Future<Either<Failure, List<CartItem>>> restoreItem(CartItem item);

  Future<Either<Failure, Unit>> clear();
}
