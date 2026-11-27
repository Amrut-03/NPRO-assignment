import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/state_views.dart';
import '../bloc/orders_bloc.dart';
import '../widgets/order_card.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OrdersBloc>()..add(const OrdersSubscriptionRequested()),
      child: const OrdersView(),
    );
  }
}

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: Column(
        children: [
          const OfflineBanner(message: 'Offline. Showing saved orders.'),
          Expanded(
            child: BlocBuilder<OrdersBloc, OrdersState>(
              builder: (context, state) {
                if (state.status == OrdersStatus.loading) {
                  return const LoadingView(message: 'Loading orders…');
                }
                if (state.status == OrdersStatus.failure &&
                    state.orders.isEmpty) {
                  return ErrorView(
                    message: state.errorMessage ?? 'Could not load orders.',
                    onRetry: () => context.read<OrdersBloc>().add(
                      const OrdersSubscriptionRequested(),
                    ),
                  );
                }
                if (state.isEmpty) {
                  return EmptyView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'Orders you place will appear here.',
                    actionLabel: 'Start selling',
                    onAction: () => context.go(Routes.products),
                  );
                }
                final revenue = state.orders.fold<double>(
                  0,
                  (sum, o) => sum + o.totalAmount,
                );
                return ListView.separated(
                  key: const Key('orders_list'),
                  padding: const EdgeInsets.all(16),
                  itemCount: state.orders.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return _Summary(
                        count: state.orders.length,
                        revenue: revenue,
                      );
                    }
                    final order = state.orders[i - 1];
                    return OrderCard(key: ValueKey(order.id), order: order);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.count, required this.revenue});

  final int count;
  final double revenue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          stat('Orders', '$count'),
          stat('Total sales', Formatters.currency(revenue)),
        ],
      ),
    );
  }
}
