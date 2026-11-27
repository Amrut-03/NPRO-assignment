part of 'products_bloc.dart';

enum ProductsStatus { initial, loading, success, failure }

final class ProductsState extends Equatable {
  const ProductsState({
    this.status = ProductsStatus.initial,
    this.products = const [],
    this.query = '',
    this.hasReachedMax = false,
    this.isLoadingMore = false,
    this.isFromCache = false,
    this.errorMessage,
    this.loadMoreError,
  });

  final ProductsStatus status;
  final List<Product> products;
  final String query;
  final bool hasReachedMax;
  final bool isLoadingMore;
  final bool isFromCache;
  final String? errorMessage;
  final String? loadMoreError;

  bool get isEmpty => status == ProductsStatus.success && products.isEmpty;

  ProductsState copyWith({
    ProductsStatus? status,
    List<Product>? products,
    String? query,
    bool? hasReachedMax,
    bool? isLoadingMore,
    bool? isFromCache,
    String? errorMessage,
    String? loadMoreError,
  }) {
    return ProductsState(
      status: status ?? this.status,
      products: products ?? this.products,
      query: query ?? this.query,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFromCache: isFromCache ?? this.isFromCache,
      // Messages are one-shot: cleared unless explicitly provided.
      errorMessage: errorMessage,
      loadMoreError: loadMoreError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    query,
    hasReachedMax,
    isLoadingMore,
    isFromCache,
    errorMessage,
    loadMoreError,
  ];
}
