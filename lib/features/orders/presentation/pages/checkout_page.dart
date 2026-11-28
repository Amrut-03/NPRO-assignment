import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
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
                    qty: i.quantity,
                    price: i.price,
                    total: i.lineTotal,
                  ),
              ]
            : [
                for (final i in cart.items)
                  (
                    title: i.title,
                    qty: i.quantity,
                    price: i.price,
                    total: i.lineTotal,
                  ),
              ];
        final totalAmount = placed?.totalAmount ?? cart.totalAmount;
        final totalQuantity = placed?.totalQuantity ?? cart.totalQuantity;
        return Scaffold(
          appBar: AppBar(title: const Text('Checkout')),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PrimaryButton(
                key: const Key('place_order_button'),
                label: 'Place order • ${Formatters.currency(totalAmount)}',
                isLoading: state.isSubmitting,
                onPressed:
                    cart.isEmpty || state.status == CheckoutStatus.success
                    ? null
                    : _submit,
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
                  padding: const EdgeInsets.all(16),
                  children: [
                    Form(
                      key: _formKey,
                      child: AppTextField(
                        key: const Key('customer_name'),
                        controller: _customerName,
                        label: 'Customer name',
                        hint: 'Who is buying?',
                        prefixIcon: Icons.person_outline,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        enabled: !state.isSubmitting,
                        validator: (v) =>
                            Validators.name(v, field: 'Customer name'),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Order summary',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          for (final item in lines)
                            ListTile(
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${item.qty} × '
                                '${Formatters.currency(item.price)}',
                              ),
                              trailing: Text(
                                Formatters.currency(item.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const Divider(height: 1),
                          ListTile(
                            title: Text(
                              'Total (${Formatters.itemCount(totalQuantity)})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            trailing: Text(
                              Formatters.currency(totalAmount),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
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

class _OrderSuccessDialog extends StatelessWidget {
  const _OrderSuccessDialog({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.check_circle_rounded,
        color: Colors.green,
        size: 56,
      ),
      title: const Text('Order placed'),
      content: Text(
        'Order #${order.shortId} for ${order.customerName}\n'
        'Total ${Formatters.currency(order.totalAmount)}'
        '${order.isSynced ? '' : '\n\nSaved offline. It will upload automatically when you are back online.'}',
        textAlign: TextAlign.center,
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('View orders'),
        ),
      ],
    );
  }
}
