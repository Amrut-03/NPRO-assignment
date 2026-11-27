part of 'products_bloc.dart';

sealed class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => [];
}

/// First load of the product list.
final class ProductsStarted extends ProductsEvent {
  const ProductsStarted();
}

/// Pull-to-refresh, or the connection came back.
final class ProductsRefreshed extends ProductsEvent {
  const ProductsRefreshed({this.completer});

  /// Completed when the refresh finishes, so a RefreshIndicator can stop.
  final Completer<void>? completer;
}

/// User scrolled near the end of the list.
final class ProductsNextPageRequested extends ProductsEvent {
  const ProductsNextPageRequested();
}

final class ProductsSearchChanged extends ProductsEvent {
  const ProductsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
