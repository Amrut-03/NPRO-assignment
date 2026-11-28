import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/connectivity_cubit.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/products_bloc.dart';
import '../widgets/product_card.dart';
import '../widgets/product_grid_delegate.dart';
import '../widgets/product_grid_skeleton.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<ProductsBloc>().state.query;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scrollController.position;
    // Request the next page a little before the user hits the bottom.
    if (position.pixels >= position.maxScrollExtent - 400) {
      context.read<ProductsBloc>().add(const ProductsNextPageRequested());
    }
  }

  void _search(String value) {
    setState(() {}); // Updates the clear button.
    context.read<ProductsBloc>().add(ProductsSearchChanged(value));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ConnectivityCubit, ConnectivityStatus>(
      // Back online after being offline: refresh the cache automatically.
      listenWhen: (prev, curr) =>
          prev == ConnectivityStatus.offline &&
          curr == ConnectivityStatus.online,
      listener: (context, _) {
        context.read<ProductsBloc>().add(const ProductsRefreshed());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Back online. Refreshing products…')),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          title: const _Greeting(),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(68),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                key: const Key('products_search'),
                controller: _searchController,
                onChanged: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search products, brands, categories',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _search('');
                          },
                        ),
                ),
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: BlocConsumer<ProductsBloc, ProductsState>(
                listenWhen: (p, c) =>
                    c.loadMoreError != null && p.loadMoreError == null,
                listener: (context, state) => ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(state.loadMoreError!))),
                builder: (context, state) => switch (state.status) {
                  ProductsStatus.initial ||
                  ProductsStatus.loading => const ProductGridSkeleton(),
                  ProductsStatus.failure => ErrorView(
                    message: state.errorMessage ?? 'Could not load products.',
                    onRetry: () => context.read<ProductsBloc>().add(
                      ProductsSearchChanged(state.query),
                    ),
                  ),
                  ProductsStatus.success when state.products.isEmpty =>
                    EmptyView(
                      icon: Icons.search_off_rounded,
                      title: state.query.isEmpty
                          ? 'No products yet'
                          : 'No results for "${state.query}"',
                      message: state.isFromCache
                          ? 'Offline search only covers saved products.'
                          : 'Try a different keyword.',
                    ),
                  ProductsStatus.success => _ProductGrid(
                    state: state,
                    controller: _scrollController,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.state, required this.controller});

  final ProductsState state;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () {
        final completer = Completer<void>();
        context.read<ProductsBloc>().add(
          ProductsRefreshed(completer: completer),
        );
        return completer.future;
      },
      child: CustomScrollView(
        key: const Key('products_grid'),
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _ResultsHeader(state: state)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            sliver: SliverGrid.builder(
              gridDelegate: productGridDelegate(context),
              itemCount: state.products.length,
              itemBuilder: (context, index) {
                final product = state.products[index];
                return ProductCard(
                  key: ValueKey(product.id),
                  product: product,
                  onTap: () => context.push(Routes.productDetails(product.id)),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: state.isLoadingMore
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : state.hasReachedMax
                    ? Text(
                        'You have seen all ${state.products.length} products',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = context.select(
      (AuthBloc bloc) => bloc.state.user?.name.split(' ').first ?? '',
    );
    final hour = DateTime.now().hour;
    final salutation = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name.isEmpty ? salutation : '$salutation, $name',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        const Text('Products'),
      ],
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.state});

  final ProductsState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = state.products.length;
    final label = state.query.isEmpty
        ? (state.hasReachedMax ? '$count products' : 'All products')
        : '$count ${count == 1 ? 'result' : 'results'} for "${state.query}"';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (state.isFromCache) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.offline_pin_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Showing products saved on this device',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
