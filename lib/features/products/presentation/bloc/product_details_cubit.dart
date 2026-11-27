import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/product.dart';
import '../../domain/usecases/product_usecases.dart';

enum DetailsStatus { loading, success, failure }

final class ProductDetailsState extends Equatable {
  const ProductDetailsState({
    this.status = DetailsStatus.loading,
    this.product,
    this.errorMessage,
  });

  final DetailsStatus status;
  final Product? product;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, product, errorMessage];
}

class ProductDetailsCubit extends Cubit<ProductDetailsState> {
  ProductDetailsCubit(this._getProductDetails)
    : super(const ProductDetailsState());

  final GetProductDetails _getProductDetails;

  Future<void> load(int id) async {
    emit(const ProductDetailsState());
    final result = await _getProductDetails(id);
    emit(
      result.match(
        (f) => ProductDetailsState(
          status: DetailsStatus.failure,
          errorMessage: f.message,
        ),
        (p) => ProductDetailsState(status: DetailsStatus.success, product: p),
      ),
    );
  }
}
