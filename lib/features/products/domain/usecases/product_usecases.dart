import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/product.dart';
import '../entities/product_page.dart';
import '../repositories/product_repository.dart';

class GetProducts implements UseCase<ProductPage, PageParams> {
  const GetProducts(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, ProductPage>> call(PageParams params) =>
      _repository.getProducts(limit: params.limit, skip: params.skip);
}

class SearchProducts implements UseCase<ProductPage, SearchParams> {
  const SearchProducts(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, ProductPage>> call(SearchParams params) {
    final query = params.query.trim();
    if (query.isEmpty) {
      return _repository.getProducts(limit: params.limit, skip: params.skip);
    }
    return _repository.searchProducts(
      query: query,
      limit: params.limit,
      skip: params.skip,
    );
  }
}

class GetProductDetails implements UseCase<Product, int> {
  const GetProductDetails(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, Product>> call(int id) =>
      _repository.getProductById(id);
}

class SyncProducts implements UseCase<int, NoParams> {
  const SyncProducts(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, int>> call(NoParams params) => _repository.syncAll();
}

class PageParams extends Equatable {
  const PageParams({this.limit = AppConstants.pageSize, this.skip = 0});

  final int limit;
  final int skip;

  @override
  List<Object?> get props => [limit, skip];
}

class SearchParams extends PageParams {
  const SearchParams({required this.query, super.limit, super.skip});

  final String query;

  @override
  List<Object?> get props => [query, limit, skip];
}
