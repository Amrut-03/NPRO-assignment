import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/network_image_view.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../domain/entities/product.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = AppPalette.of(context);
    final inCart = context.select(
      (CartBloc bloc) => bloc.state.quantityOf(product.id),
    );
    final hasDiscount = product.discountPercentage >= 1;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'product-${product.id}',
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Opacity(
                            opacity: product.inStock ? 1 : 0.45,
                            child: NetworkImageView(
                              url: product.thumbnail,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (hasDiscount && product.inStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: _Pill(
                          label: '-${product.discountPercentage.round()}%',
                          background: scheme.tertiary,
                          foreground: scheme.onTertiary,
                        ),
                      ),
                    if (!product.inStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: _Pill(
                          label: 'Sold out',
                          background: scheme.inverseSurface,
                          foreground: scheme.onInverseSurface,
                        ),
                      ),
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: _Pill(
                        icon: Icons.star_rounded,
                        iconColor: palette.rating,
                        label: product.rating.toStringAsFixed(1),
                        background: scheme.surfaceContainerLowest,
                        foreground: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.capitalize(product.category).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 0.6,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 36,
                      child: Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          height: 1.25,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasDiscount)
                                Text(
                                  Formatters.currency(product.originalPrice),
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    decoration: TextDecoration.lineThrough,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Formatters.currency(product.price),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _QuickAddButton(product: product, inCart: inCart),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Adds the product without opening the details screen. Shows how many are
/// already in the cart.
class _QuickAddButton extends StatelessWidget {
  const _QuickAddButton({required this.product, required this.inCart});

  final Product product;
  final int inCart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final atLimit = product.stock > 0 && inCart >= product.stock;
    final enabled = product.inStock && !atLimit;

    return Tooltip(
      message: !product.inStock
          ? 'Out of stock'
          : atLimit
          ? 'All stock is in the cart'
          : 'Add to cart',
      child: Material(
        color: !product.inStock
            ? scheme.surfaceContainerHigh
            : inCart > 0
            ? scheme.primaryContainer
            : scheme.primary,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
        child: InkWell(
          key: Key('quick_add_${product.id}'),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  context.read<CartBloc>().add(CartProductAdded(product));
                }
              : null,
          child: SizedBox(
            height: 36,
            width: inCart > 0 ? 48 : 36,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: !product.inStock
                  ? Icon(
                      Icons.block_rounded,
                      key: const ValueKey('na'),
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    )
                  : inCart > 0
                  ? Row(
                      key: ValueKey('in-$inCart'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag_rounded,
                          size: 15,
                          color: scheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$inCart',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    )
                  : Icon(
                      Icons.add_rounded,
                      key: const ValueKey('add'),
                      color: scheme.onPrimary,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.iconColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 8 : 5, 3, 8, 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: iconColor ?? foreground),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
