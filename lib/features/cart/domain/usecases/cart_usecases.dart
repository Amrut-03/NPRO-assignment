import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/cart_item.dart';
import '../repositories/cart_repository.dart';

class GetCartItems implements UseCase<List<CartItem>, NoParams> {
  const GetCartItems(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, List<CartItem>>> call(NoParams params) =>
      _repository.getItems();
}

class AddToCart implements UseCase<List<CartItem>, Product> {
  const AddToCart(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, List<CartItem>>> call(Product product) {
    if (!product.inStock) {
      return Future.value(
        const Left(ValidationFailure('This product is out of stock.')),
      );
    }
    return _repository.addProduct(product);
  }
}

class UpdateCartQuantity
    implements UseCase<List<CartItem>, UpdateQuantityParams> {
  const UpdateCartQuantity(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, List<CartItem>>> call(UpdateQuantityParams params) {
    if (params.quantity < 0) {
      return Future.value(
        const Left(ValidationFailure('Quantity cannot be negative.')),
      );
    }
    return _repository.updateQuantity(params.productId, params.quantity);
  }
}

class UpdateQuantityParams extends Equatable {
  const UpdateQuantityParams({required this.productId, required this.quantity});

  final int productId;
  final int quantity;

  @override
  List<Object?> get props => [productId, quantity];
}

class RestoreCartItem implements UseCase<List<CartItem>, CartItem> {
  const RestoreCartItem(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, List<CartItem>>> call(CartItem item) =>
      _repository.restoreItem(item);
}

class RemoveFromCart implements UseCase<List<CartItem>, int> {
  const RemoveFromCart(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, List<CartItem>>> call(int productId) =>
      _repository.removeItem(productId);
}

class ClearCart implements UseCase<Unit, NoParams> {
  const ClearCart(this._repository);

  final CartRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) => _repository.clear();
}
