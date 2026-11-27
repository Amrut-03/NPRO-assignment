import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/network/network_info.dart';
import 'package:npro_smart_retail/core/services/error_reporter.dart';
import 'package:npro_smart_retail/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:npro_smart_retail/features/auth/domain/repositories/auth_repository.dart';
import 'package:npro_smart_retail/features/auth/domain/usecases/auth_usecases.dart';
import 'package:npro_smart_retail/features/products/data/datasources/product_local_data_source.dart';
import 'package:npro_smart_retail/features/products/data/datasources/product_remote_data_source.dart';
import 'package:npro_smart_retail/features/products/domain/usecases/product_usecases.dart';

class MockNetworkInfo extends Mock implements NetworkInfo {}

class MockErrorReporter extends Mock implements ErrorReporter {}

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockSignIn extends Mock implements SignIn {}

class MockSignUp extends Mock implements SignUp {}

class MockSignOut extends Mock implements SignOut {}

class MockWatchAuthState extends Mock implements WatchAuthState {}

/// Error reporter that silently accepts every call.
MockErrorReporter silentErrorReporter() {
  final reporter = MockErrorReporter();
  when(
    () => reporter.recordError(
      any(),
      any(),
      reason: any(named: 'reason'),
      fatal: any(named: 'fatal'),
    ),
  ).thenAnswer((_) async {});
  when(() => reporter.setUserId(any())).thenAnswer((_) async {});
  when(() => reporter.log(any())).thenAnswer((_) async {});
  return reporter;
}

class MockProductRemoteDataSource extends Mock
    implements ProductRemoteDataSource {}

class MockProductLocalDataSource extends Mock
    implements ProductLocalDataSource {}

class MockSearchProducts extends Mock implements SearchProducts {}

class MockSyncProducts extends Mock implements SyncProducts {}
