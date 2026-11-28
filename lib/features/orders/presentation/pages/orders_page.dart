import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/order.dart';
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
                final rows = _rows(state.orders);
                return ListView.builder(
                  key: const Key('orders_list'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: rows.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return _Summary(
                        count: state.orders.length,
                        revenue: revenue,
                        pending: state.orders.where((o) => !o.isSynced).length,
                      );
                    }
                    return switch (rows[i - 1]) {
                      final String day => _DayHeader(label: day),
                      final Order order => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OrderCard(key: ValueKey(order.id), order: order),
                      ),
                      _ => const SizedBox.shrink(),
                    };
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

/// Orders arrive newest first; insert a day label before each new day.
List<Object> _rows(List<Order> orders) {
  final rows = <Object>[];
  String? current;
  for (final order in orders) {
    final day = Formatters.dayLabel(order.createdAt);
    if (day != current) {
      rows.add(day);
      current = day;
    }
    rows.add(order);
  }
  return rows;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.count,
    required this.revenue,
    required this.pending,
  });

  final int count;
  final double revenue;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const onGradient = Colors.white;
    final muted = onGradient.withValues(alpha: 0.75);

    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: onGradient,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppPalette.of(context).brandGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up_rounded, color: muted, size: 18),
              const SizedBox(width: 6),
              Text(
                'Total sales',
                style: theme.textTheme.labelLarge?.copyWith(color: muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Formatters.currency(revenue),
              style: theme.textTheme.headlineLarge?.copyWith(color: onGradient),
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: onGradient.withValues(alpha: 0.18)),
          const SizedBox(height: 14),
          Row(
            children: [
              stat('Orders', '$count'),
              stat(
                'Avg. order',
                Formatters.currency(count == 0 ? 0 : revenue / count),
              ),
              stat('Pending sync', '$pending'),
            ],
          ),
        ],
      ),
    );
  }
}
