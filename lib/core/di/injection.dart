import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_form_cubit.dart';
import '../network/connectivity_cubit.dart';
import '../network/network_info.dart';
import '../services/error_reporter.dart';

/// Service locator. Registrations are grouped per feature so the dependency
/// graph is easy to follow: external -> core -> data -> domain -> presentation.
final sl = GetIt.instance;

Future<void> configureDependencies() async {
  _registerExternal();
  _registerCore();
  _registerAuth();
}

void _registerExternal() {
  sl
    ..registerLazySingleton(() => FirebaseAuth.instance)
    ..registerLazySingleton(() => FirebaseFirestore.instance)
    ..registerLazySingleton(() => FirebaseCrashlytics.instance)
    ..registerLazySingleton(InternetConnection.new);
}

void _registerCore() {
  sl
    ..registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()))
    ..registerLazySingleton<ErrorReporter>(() => CrashlyticsErrorReporter(sl()))
    ..registerLazySingleton(() => ConnectivityCubit(sl()));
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
