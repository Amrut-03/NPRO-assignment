import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.dense = false,
  });

  final int quantity;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// Smaller variant for list rows.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final size = dense ? 34.0 : 44.0;

    Widget button({
      required Key key,
      required String tooltip,
      required IconData icon,
      required VoidCallback? onPressed,
      Color? color,
    }) => SizedBox.square(
      dimension: size,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        iconSize: dense ? 18 : 20,
        color: color ?? scheme.onSurface,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
        ),
        icon: Icon(icon),
        onPressed: onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed();
              },
      ),
    );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            key: const Key('qty_decrement'),
            tooltip: quantity <= 1 ? 'Remove' : 'Decrease quantity',
            icon: quantity <= 1
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            color: quantity <= 1 ? scheme.error : null,
            onPressed: onDecrement,
          ),
          SizedBox(
            width: dense ? 28 : 36,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: KeyedSubtree(
                key: ValueKey(quantity),
                child: Text(
                  '$quantity',
                  key: const Key('qty_value'),
                  textAlign: TextAlign.center,
                  style:
                      (dense
                              ? theme.textTheme.titleSmall
                              : theme.textTheme.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          button(
            key: const Key('qty_increment'),
            tooltip: 'Increase quantity',
            icon: Icons.add_rounded,
            onPressed: onIncrement,
          ),
        ],
      ),
    );
  }
}
