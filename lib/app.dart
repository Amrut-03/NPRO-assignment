import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/constants/app_constants.dart';
import 'core/di/injection.dart';
import 'core/network/connectivity_cubit.dart';
import 'core/router/app_router.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/cart/presentation/bloc/cart_bloc.dart';
import 'features/products/presentation/bloc/products_bloc.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<AuthBloc>()),
        BlocProvider.value(value: sl<ConnectivityCubit>()),
        BlocProvider(create: (_) => sl<CartBloc>()..add(const CartStarted())),
        BlocProvider(
          create: (_) => sl<ProductsBloc>()..add(const ProductsStarted()),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  void _showSnack(String message, {SnackBarAction? action}) {
    rootScaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          // Leave time to reach "Undo".
          duration: Duration(seconds: action == null ? 2 : 4),
          // An action keeps the snackbar open on Android 13+ unless set.
          persist: false,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            switch (state.status) {
              case AuthStatus.authenticated:
                unawaited(
                  sl<PushNotificationService>().registerToken(state.user!.uid),
                );
              case AuthStatus.unauthenticated:
                // The cart belongs to the session; start fresh for the next user.
                context.read<CartBloc>().add(const CartCleared());
              case AuthStatus.unknown:
                break;
            }
          },
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (p, c) => c.message != null || c.errorMessage != null,
          listener: (context, state) {
            final removed = state.removedItem;
            _showSnack(
              state.errorMessage ?? state.message!,
              action: removed == null
                  ? null
                  : SnackBarAction(
                      label: 'Undo',
                      onPressed: () => context.read<CartBloc>().add(
                        CartItemRestored(removed),
                      ),
                    ),
            );
          },
        ),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: sl<AppRouter>().router,
      ),
    );
  }
}
