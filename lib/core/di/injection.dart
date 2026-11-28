import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_form_cubit.dart';
import '../../features/cart/data/datasources/cart_local_data_source.dart';
import '../../features/cart/data/repositories/cart_repository_impl.dart';
import '../../features/cart/domain/repositories/cart_repository.dart';
import '../../features/cart/domain/usecases/cart_usecases.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/orders/data/datasources/order_remote_data_source.dart';
import '../../features/orders/data/repositories/order_repository_impl.dart';
import '../../features/orders/domain/repositories/order_repository.dart';
import '../../features/orders/domain/usecases/order_usecases.dart';
import '../../features/orders/presentation/bloc/checkout_cubit.dart';
import '../../features/orders/presentation/bloc/orders_bloc.dart';
import '../../features/products/data/datasources/product_local_data_source.dart';
import '../../features/products/data/datasources/product_remote_data_source.dart';
import '../../features/products/data/repositories/product_repository_impl.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/products/domain/usecases/product_usecases.dart';
import '../../features/products/presentation/bloc/product_details_cubit.dart';
import '../../features/products/presentation/bloc/products_bloc.dart';
import '../../features/profile/presentation/bloc/profile_cubit.dart';
import '../database/app_database.dart';
import '../network/connectivity_cubit.dart';
import '../network/dio_client.dart';
import '../network/network_info.dart';
import '../router/app_router.dart';
import '../services/error_reporter.dart';
import '../services/local_notification_service.dart';
import '../services/push_notification_service.dart';

/// Service locator. Registrations are grouped per feature so the dependency
/// graph is easy to follow: external -> core -> data -> domain -> presentation.
final sl = GetIt.instance;

Future<void> configureDependencies() async {
  _registerExternal();
  _registerCore();
  _registerAuth();
  _registerProducts();
  _registerCart();
  _registerOrders();
  _registerAppLevel();
}

void _registerExternal() {
  sl
    ..registerLazySingleton(() => FirebaseAuth.instance)
    ..registerLazySingleton(() => FirebaseFirestore.instance)
    ..registerLazySingleton(() => FirebaseCrashlytics.instance)
    ..registerLazySingleton(() => FirebaseMessaging.instance)
    // Reachability is polled every 10 s; an OS network change (Wi-Fi, mobile
    // data, airplane mode) also triggers an immediate check.
    ..registerLazySingleton(
      () => InternetConnection.createInstance(
        triggerStream: Connectivity().onConnectivityChanged,
      ),
    )
    ..registerLazySingleton<Dio>(DioClient.create)
    ..registerLazySingleton(AppDatabase.new)
    ..registerLazySingleton(FlutterLocalNotificationsPlugin.new);
}

void _registerCore() {
  sl
    ..registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()))
    ..registerLazySingleton<ErrorReporter>(() => CrashlyticsErrorReporter(sl()))
    ..registerLazySingleton(() => ConnectivityCubit(sl()))
    ..registerLazySingleton<LocalNotificationService>(
      () => LocalNotificationServiceImpl(sl()),
    );
}

void _registerAuth() {
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => FirebaseAuthDataSource(sl(), sl()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(remote: sl(), errorReporter: sl()),
    )
    ..registerLazySingleton(() => SignIn(sl()))
    ..registerLazySingleton(() => SignUp(sl()))
    ..registerLazySingleton(() => SignOut(sl()))
    ..registerLazySingleton(() => WatchAuthState(sl()))
    ..registerLazySingleton(() => AuthBloc(watchAuthState: sl(), signOut: sl()))
    ..registerFactory(() => LoginCubit(sl()))
    ..registerFactory(() => RegisterCubit(sl()));
}

void _registerProducts() {
  sl
    ..registerLazySingleton<ProductRemoteDataSource>(
      () => ProductRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ProductLocalDataSource>(
      () => ProductLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(
        remote: sl(),
        local: sl(),
        networkInfo: sl(),
        errorReporter: sl(),
      ),
    )
    ..registerLazySingleton(() => GetProducts(sl()))
    ..registerLazySingleton(() => SearchProducts(sl()))
    ..registerLazySingleton(() => GetProductDetails(sl()))
    ..registerLazySingleton(() => SyncProducts(sl()))
    ..registerFactory(
      () => ProductsBloc(searchProducts: sl(), syncProducts: sl()),
    )
    ..registerFactory(() => ProductDetailsCubit(sl()));
}

void _registerCart() {
  sl
    ..registerLazySingleton<CartLocalDataSource>(
      () => CartLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<CartRepository>(
      () => CartRepositoryImpl(local: sl(), errorReporter: sl()),
    )
    ..registerLazySingleton(() => GetCartItems(sl()))
    ..registerLazySingleton(() => AddToCart(sl()))
    ..registerLazySingleton(() => UpdateCartQuantity(sl()))
    ..registerLazySingleton(() => RemoveFromCart(sl()))
    ..registerLazySingleton(() => RestoreCartItem(sl()))
    ..registerLazySingleton(() => ClearCart(sl()))
    ..registerFactory(
      () => CartBloc(
        getCartItems: sl(),
        addToCart: sl(),
        updateQuantity: sl(),
        removeFromCart: sl(),
        restoreCartItem: sl(),
        clearCart: sl(),
      ),
    );
}

void _registerOrders() {
  sl
    ..registerLazySingleton<OrderRemoteDataSource>(
      () => FirestoreOrderDataSource(
        sl(),
        onBackgroundError: (e, st) => sl<ErrorReporter>().recordError(
          e,
          st,
          reason: 'queued order write',
        ),
      ),
    )
    ..registerLazySingleton<OrderRepository>(
      () => OrderRepositoryImpl(
        remote: sl(),
        authRepository: sl(),
        networkInfo: sl(),
        errorReporter: sl(),
      ),
    )
    ..registerLazySingleton(() => PlaceOrder(sl()))
    ..registerLazySingleton(() => WatchOrders(sl()))
    ..registerFactory(() => OrdersBloc(sl()))
    ..registerFactory(
      () => CheckoutCubit(placeOrder: sl(), notifications: sl()),
    );
}

void _registerAppLevel() {
  sl
    ..registerLazySingleton<PushNotificationService>(
      () => FcmPushNotificationService(
        messaging: sl(),
        firestore: sl(),
        localNotifications: sl(),
      ),
    )
    ..registerLazySingleton(() => AppRouter(sl()))
    ..registerFactory(
      () => ProfileCubit(
        productRepository: sl(),
        syncProducts: sl(),
        signOut: sl(),
        push: sl(),
        errorReporter: sl(),
      ),
    );
}
