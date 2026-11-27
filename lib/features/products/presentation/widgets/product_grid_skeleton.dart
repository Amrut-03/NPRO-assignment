import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'product_grid_delegate.dart';

/// Shimmer placeholder shown while the first page is loading.
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: scheme.surface,
      child: GridView.builder(
        key: const Key('products_loading'),
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: productGridDelegate(context),
        itemCount: 6,
        itemBuilder: (_, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
