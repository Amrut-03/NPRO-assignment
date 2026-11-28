import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/network_image_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/product.dart';
import '../bloc/product_details_cubit.dart';

class ProductDetailsPage extends StatelessWidget {
  const ProductDetailsPage({super.key, required this.productId, this.bottom});

  final int productId;

  /// Bottom action area (the add-to-cart bar), built with the loaded product.
  final Widget Function(Product product)? bottom;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProductDetailsCubit>()..load(productId),
      child: BlocBuilder<ProductDetailsCubit, ProductDetailsState>(
        builder: (context, state) {
          final product = state.product;
          return Scaffold(
            appBar: state.status == DetailsStatus.success
                ? null
                : AppBar(title: const Text('Product details')),
            bottomNavigationBar: product != null && bottom != null
                ? bottom!(product)
                : null,
            body: switch (state.status) {
              DetailsStatus.loading => const LoadingView(),
              DetailsStatus.failure => ErrorView(
                message: state.errorMessage ?? 'Could not load product.',
                onRetry: () =>
                    context.read<ProductDetailsCubit>().load(productId),
              ),
              DetailsStatus.success => _DetailsBody(product: product!),
            },
          );
        },
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = AppPalette.of(context);
    final hasDiscount = product.discountPercentage >= 1;
    final lowStock = product.inStock && product.stock <= 5;
    final stockColor = !product.inStock
        ? scheme.error
        : lowStock
        ? palette.warning
        : palette.success;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          stretch: true,
          expandedHeight: 360,
          backgroundColor: scheme.surfaceContainerLowest,
          leading: Padding(
            padding: const EdgeInsets.all(6),
            child: IconButton.filledTonal(
              tooltip: 'Back',
              style: IconButton.styleFrom(
                backgroundColor: scheme.surface.withValues(alpha: 0.9),
              ),
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          title: const Text('Product details'),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            background: ColoredBox(
              color: scheme.surfaceContainerLowest,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: kToolbarHeight),
                  child: _ImageGallery(product: product),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Tag(
                      icon: Icons.category_outlined,
                      label: Formatters.capitalize(product.category),
                    ),
                    if (product.brand != null)
                      _Tag(icon: Icons.sell_outlined, label: product.brand!),
                  ],
                ),
                const SizedBox(height: 14),
                Text(product.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.star_rounded, color: palette.rating, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      product.rating.toStringAsFixed(1),
                      style: theme.textTheme.titleSmall,
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Icon(
                      product.inStock
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 18,
                      color: stockColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      !product.inStock
                          ? 'Out of stock'
                          : lowStock
                          ? 'Only ${product.stock} left'
                          : '${product.stock} in stock',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: stockColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Price',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                Text(
                                  Formatters.currency(product.price),
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(color: scheme.primary),
                                ),
                                if (hasDiscount)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      Formatters.currency(
                                        product.originalPrice,
                                      ),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            decoration:
                                                TextDecoration.lineThrough,
                                            color: scheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (hasDiscount)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.tertiary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm,
                            ),
                          ),
                          child: Text(
                            '${product.discountPercentage.toStringAsFixed(0)}% off',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.tertiary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Description', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  product.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                ..._infoSection(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _infoSection(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <(IconData, String, String?)>[
      (Icons.inventory_2_outlined, 'Availability', product.availabilityStatus),
      (Icons.verified_outlined, 'Warranty', product.warrantyInformation),
      (Icons.local_shipping_outlined, 'Shipping', product.shippingInformation),
      (Icons.assignment_return_outlined, 'Returns', product.returnPolicy),
    ].where((r) => r.$3 != null && r.$3!.isNotEmpty).toList();
    if (rows.isEmpty) return const [];

    return [
      Text('Details', style: theme.textTheme.titleMedium),
      const SizedBox(height: 10),
      Card(
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(indent: 72),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: IconTile(icon: rows[i].$1, size: 40),
                title: Text(rows[i].$2),
                subtitle: Text(rows[i].$3!),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onPrimaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageGallery extends StatefulWidget {
  const _ImageGallery({required this.product});

  final Product product;

  @override
  State<_ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<_ImageGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = product.images.isEmpty
        ? [product.thumbnail]
        : product.images;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final image = Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                child: NetworkImageView(url: images[i], fit: BoxFit.contain),
              );
              return i == 0
                  ? Hero(tag: 'product-${product.id}', child: image)
                  : image;
            },
          ),
        ),
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < images.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: i == _index ? 18 : 6,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
