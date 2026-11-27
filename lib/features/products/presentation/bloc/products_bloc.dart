import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/product_usecases.dart';

part 'products_event.dart';
part 'products_state.dart';

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  ProductsBloc({
    required SearchProducts searchProducts,
    required SyncProducts syncProducts,
    this.pageSize = AppConstants.pageSize,
    this.debounce = AppConstants.searchDebounce,
  }) : _searchProducts = searchProducts,
       _syncProducts = syncProducts,
       super(const ProductsState()) {
    on<ProductsStarted>(_onStarted, transformer: droppable());
    on<ProductsRefreshed>(_onRefreshed, transformer: sequential());
    // Ignore extra scroll events while a page is already loading.
    on<ProductsNextPageRequested>(_onNextPage, transformer: droppable());
    // Wait for the user to stop typing, and cancel outdated searches.
    on<ProductsSearchChanged>(_onSearchChanged, transformer: restartable());
  }

  final SearchProducts _searchProducts;
  final SyncProducts _syncProducts;
  final int pageSize;
  final Duration debounce;

  Future<void> _onStarted(
    ProductsStarted event,
    Emitter<ProductsState> emit,
  ) async {
    if (state.status == ProductsStatus.success) return;
    await _loadFirstPage(emit, query: state.query);
  }

  Future<void> _onRefreshed(
    ProductsRefreshed event,
    Emitter<ProductsState> emit,
  ) async {
    // Full catalogue sync first (keeps the cache in step with the server),
    // then reload what the user is looking at. A failed sync is not fatal:
    // the page load below falls back to cached data.
    try {
      await _syncProducts(const NoParams());
      await _loadFirstPage(emit, query: state.query, keepItems: true);
    } finally {
      event.completer?.complete();
    }
  }

  Future<void> _onSearchChanged(
    ProductsSearchChanged event,
    Emitter<ProductsState> emit,
  ) async {
    final query = event.query.trim();
    if (query == state.query && state.status == ProductsStatus.success) return;

    // Debounce: `restartable` cancels this handler when a newer keystroke
    // arrives, so only the last query (after a short pause) hits the API.
    await Future<void>.delayed(debounce);
    if (emit.isDone) return;
    await _loadFirstPage(emit, query: query);
  }

  Future<void> _onNextPage(
    ProductsNextPageRequested event,
    Emitter<ProductsState> emit,
  ) async {
    if (state.hasReachedMax ||
        state.isLoadingMore ||
        state.status != ProductsStatus.success) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true));

    final result = await _searchProducts(
      SearchParams(
        query: state.query,
        limit: pageSize,
        skip: state.products.length,
      ),
    );

    result.match(
      (failure) => emit(
        state.copyWith(isLoadingMore: false, loadMoreError: failure.message),
      ),
      (page) {
        // Guard against overlapping items if the source changed.
        final known = state.products.map((p) => p.id).toSet();
        final fresh = page.products.where((p) => known.add(p.id)).toList();
        emit(
          state.copyWith(
            products: [...state.products, ...fresh],
            hasReachedMax: !page.hasMore,
            isLoadingMore: false,
            isFromCache: page.fromCache,
          ),
        );
      },
    );
  }

  Future<void> _loadFirstPage(
    Emitter<ProductsState> emit, {
    required String query,
    bool keepItems = false,
  }) async {
    emit(
      state.copyWith(
        status: keepItems && state.products.isNotEmpty
            ? state.status
            : ProductsStatus.loading,
        query: query,
        products: keepItems ? state.products : const [],
        hasReachedMax: false,
        isLoadingMore: false,
      ),
    );

    final result = await _searchProducts(
      SearchParams(query: query, limit: pageSize),
    );

    result.match(
      (failure) => emit(
        state.copyWith(
          status: ProductsStatus.failure,
          errorMessage: failure.message,
          products: const [],
        ),
      ),
      (page) => emit(
        state.copyWith(
          status: ProductsStatus.success,
          products: page.products,
          hasReachedMax: !page.hasMore,
          isFromCache: page.fromCache,
        ),
      ),
    );
  }
}
