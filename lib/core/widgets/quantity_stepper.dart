import 'package:flutter/material.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const Key('qty_decrement'),
            visualDensity: VisualDensity.compact,
            tooltip: 'Decrease quantity',
            icon: Icon(quantity <= 1 ? Icons.delete_outline : Icons.remove),
            onPressed: onDecrement,
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$quantity',
              key: const Key('qty_value'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            key: const Key('qty_increment'),
            visualDensity: VisualDensity.compact,
            tooltip: 'Increase quantity',
            icon: const Icon(Icons.add),
            onPressed: onIncrement,
          ),
        ],
      ),
    );
  }
}
