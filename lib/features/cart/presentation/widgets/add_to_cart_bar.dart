import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';

/// Bottom bar on the product details screen.
class AddToCartBar extends StatelessWidget {
  const AddToCartBar({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: BlocBuilder<CartBloc, CartState>(
            buildWhen: (p, c) =>
                p.quantityOf(product.id) != c.quantityOf(product.id),
            builder: (context, state) {
              final bloc = context.read<CartBloc>();
              final item = state.items
                  .where((i) => i.productId == product.id)
                  .firstOrNull;

              if (!product.inStock) {
                return const FilledButton(
                  onPressed: null,
                  child: Text('Out of stock'),
                );
              }
              void add() {
                HapticFeedback.lightImpact();
                bloc.add(CartProductAdded(product));
              }

              if (item == null) {
                return FilledButton.icon(
                  key: const Key('add_to_cart'),
                  onPressed: add,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('Add to cart'),
                );
              }
              return _InCartRow(item: item);
            },
          ),
        ),
      ),
    );
  }
}

class _InCartRow extends StatelessWidget {
  const _InCartRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CartBloc>();
    return Row(
      children: [
        QuantityStepper(
          quantity: item.quantity,
          onIncrement: item.canIncrement
              ? () => bloc.add(CartItemIncremented(item))
              : null,
          onDecrement: () => bloc.add(CartItemDecremented(item)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: () => context.go(Routes.cart),
            icon: const Icon(Icons.shopping_bag_rounded),
            label: const Text('Go to cart'),
          ),
        ),
      ],
    );
  }
}
