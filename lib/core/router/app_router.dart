import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/cart/presentation/widgets/add_to_cart_bar.dart';
import '../../features/orders/presentation/pages/checkout_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/products/presentation/pages/product_details_page.dart';
import '../../features/products/presentation/pages/products_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../widgets/app_shell.dart';
import 'routes.dart';

/// Builds the app's [GoRouter]. The router listens to [AuthBloc] so that
/// signing in or out redirects automatically.
class AppRouter {
  AppRouter(this._authBloc);

  final AuthBloc _authBloc;

  final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  late final GoRouter router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    debugLogDiagnostics: false,
    refreshListenable: _StreamListenable(_authBloc.stream),
    redirect: _redirect,
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.products,
                builder: (_, _) => const ProductsPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    // Full screen (no bottom bar) on the root navigator.
                    parentNavigatorKey: _rootKey,
                    builder: (_, state) {
                      final id = int.tryParse(state.pathParameters['id'] ?? '');
                      return ProductDetailsPage(
                        productId: id ?? -1,
                        bottom: (product) => AddToCartBar(product: product),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.cart,
                builder: (_, _) => const CartPage(),
                routes: [
                  GoRoute(
                    path: 'checkout',
                    parentNavigatorKey: _rootKey,
                    builder: (_, _) => const CheckoutPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.orders,
                builder: (_, _) => const OrdersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final status = _authBloc.state.status;
    final location = state.matchedLocation;
    final onAuthPage = Routes.authRoutes.contains(location);
    final onSplash = location == Routes.splash;

    switch (status) {
      case AuthStatus.unknown:
        return onSplash ? null : Routes.splash;
      case AuthStatus.unauthenticated:
        return onAuthPage ? null : Routes.login;
      case AuthStatus.authenticated:
        return (onAuthPage || onSplash) ? Routes.products : null;
    }
  }
}

/// Adapts a stream to a [Listenable] for `refreshListenable`.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
