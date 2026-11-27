import 'package:equatable/equatable.dart';

import 'product.dart';

/// One page of products plus where it came from.
class ProductPage extends Equatable {
  const ProductPage({
    required this.products,
    required this.hasMore,
    required this.fromCache,
  });

  final List<Product> products;
  final bool hasMore;

  /// `true` when the page was served from the local database because the
  /// API was not reachable.
  final bool fromCache;

  @override
  List<Object?> get props => [products, hasMore, fromCache];
}
