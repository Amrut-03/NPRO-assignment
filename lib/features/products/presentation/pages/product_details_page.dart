import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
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
            appBar: AppBar(title: const Text('Product details')),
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

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _ImageGallery(product: product),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    label: Text(Formatters.capitalize(product.category)),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (product.brand != null)
                    Chip(
                      label: Text(product.brand!),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                product.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    product.rating.toStringAsFixed(1),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    product.inStock
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                    size: 18,
                    color: product.inStock ? Colors.green : scheme.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    product.inStock
                        ? '${product.stock} in stock'
                        : 'Out of stock',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.currency(product.price),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  if (product.discountPercentage >= 1) ...[
                    const SizedBox(width: 12),
                    Text(
                      Formatters.currency(product.originalPrice),
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${product.discountPercentage.toStringAsFixed(0)}% off',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.tertiary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Description',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.description,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 20),
              ..._infoRows(context),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _infoRows(BuildContext context) {
    final rows = <(IconData, String, String?)>[
      (Icons.inventory_2_outlined, 'Availability', product.availabilityStatus),
      (Icons.verified_outlined, 'Warranty', product.warrantyInformation),
      (Icons.local_shipping_outlined, 'Shipping', product.shippingInformation),
      (Icons.assignment_return_outlined, 'Returns', product.returnPolicy),
    ];
    return [
      for (final (icon, label, value) in rows)
        if (value != null && value.isNotEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon),
            title: Text(label),
            subtitle: Text(value),
          ),
    ];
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
        Container(
          height: 300,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          child: PageView.builder(
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final image = Padding(
                padding: const EdgeInsets.all(16),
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
            padding: const EdgeInsets.only(top: 10),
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
