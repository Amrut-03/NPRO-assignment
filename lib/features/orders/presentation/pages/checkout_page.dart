import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/network_image_view.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../domain/entities/order.dart';
import '../bloc/checkout_cubit.dart';

class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CheckoutCubit>(),
      child: const CheckoutView(),
    );
  }
}

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _customerName = TextEditingController();

  @override
  void dispose() {
    _customerName.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<CheckoutCubit>().placeOrder(
      customerName: _customerName.text,
      items: context.read<CartBloc>().state.items,
    );
  }

  Future<void> _onSuccess(Order order) async {
    context.read<CartBloc>().add(const CartCleared());
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _OrderSuccessDialog(order: order),
    );
    if (mounted) context.go(Routes.orders);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartBloc>().state;
    final theme = Theme.of(context);

    return BlocConsumer<CheckoutCubit, CheckoutState>(
      listener: (context, state) {
        if (state.status == CheckoutStatus.success && state.order != null) {
          _onSuccess(state.order!);
        } else if (state.status == CheckoutStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage ?? 'Order failed.')),
          );
        }
      },
      builder: (context, state) {
        // The cart is cleared as soon as the order is placed. Keep showing the
        // placed order behind the success dialog instead of an empty cart.
        final placed = state.status == CheckoutStatus.success
            ? state.order
            : null;
        final lines = placed != null
            ? [
                for (final i in placed.items)
                  (
                    title: i.title,
                    thumbnail: i.thumbnail,
                    qty: i.quantity,
                    price: i.price,
                    total: i.lineTotal,
                  ),
              ]
            : [
                for (final i in cart.items)
                  (
                    title: i.title,
                    thumbnail: i.thumbnail,
                    qty: i.quantity,
                    price: i.price,
                    total: i.lineTotal,
                  ),
              ];
        final totalAmount = placed?.totalAmount ?? cart.totalAmount;
        final totalQuantity = placed?.totalQuantity ?? cart.totalQuantity;
        final scheme = theme.colorScheme;
        return Scaffold(
          appBar: AppBar(title: const Text('Checkout')),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: PrimaryButton(
                  key: const Key('place_order_button'),
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Place order • ${Formatters.currency(totalAmount)}',
                  isLoading: state.isSubmitting,
                  onPressed:
                      cart.isEmpty || state.status == CheckoutStatus.success
                      ? null
                      : _submit,
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              const OfflineBanner(
                message: 'You are offline. The order will sync automatically.',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    const _SectionTitle(
                      icon: Icons.person_outline_rounded,
                      title: 'Customer',
                    ),
                    const SizedBox(height: 10),
                    Form(
                      key: _formKey,
                      child: AppTextField(
                        key: const Key('customer_name'),
                        controller: _customerName,
                        label: 'Customer name',
                        hint: 'Who is buying?',
                        prefixIcon: Icons.badge_outlined,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        enabled: !state.isSubmitting,
                        validator: (v) =>
                            Validators.name(v, field: 'Customer name'),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      icon: Icons.receipt_long_outlined,
                      title: 'Order summary',
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            for (final item in lines)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: scheme.surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusSm,
                                        ),
                                      ),
                                      child: NetworkImageView(
                                        url: item.thumbnail,
                                        fit: BoxFit.contain,
                                        borderRadius: 6,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${item.qty} × '
                                            '${Formatters.currency(item.price)}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      Formatters.currency(item.total),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6),
                              child: Divider(indent: 14, endIndent: 14),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Total (${Formatters.itemCount(totalQuantity)})',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  Text(
                                    Formatters.currency(totalAmount),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(title, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _OrderSuccessDialog extends StatelessWidget {
  const _OrderSuccessDialog({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = AppPalette.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 450),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: IconTile(
                icon: Icons.check_rounded,
                size: 72,
                color: palette.success,
              ),
            ),
            const SizedBox(height: 18),
            Text('Order placed', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Order #${order.shortId} for ${order.customerName}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Column(
                children: [
                  Text(
                    'Total',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    Formatters.currency(order.totalAmount),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (!order.isSynced) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 18,
                    color: palette.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Saved offline. It will upload automatically when '
                      'you are back online.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('View orders'),
            ),
          ],
        ),
      ),
    );
  }
}
