import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:workmanager/workmanager.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/error_reporter.dart';
import '../datasources/product_local_data_source.dart';
import '../datasources/product_remote_data_source.dart';
import '../repositories/product_repository_impl.dart';

/// Periodic background refresh of the product cache (Android WorkManager).
///
/// Android runs the job about once an hour, only when a network connection
/// is available, even if the app is closed. The job reuses the same
/// repository as the UI, so the sync rules stay in one place.
abstract final class ProductSyncWorker {
  static Future<void> schedule() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await Workmanager().initialize(productSyncCallbackDispatcher);
    await Workmanager().registerPeriodicTask(
      AppConstants.backgroundSyncUniqueName,
      AppConstants.backgroundSyncTask,
      frequency: const Duration(hours: 1),
      initialDelay: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  /// Runs one sync. Returns `true` on success; `false` asks WorkManager to
  /// retry later with back-off.
  static Future<bool> run() async {
    final database = AppDatabase();
    try {
      final repository = ProductRepositoryImpl(
        remote: ProductRemoteDataSourceImpl(DioClient.create()),
        local: ProductLocalDataSourceImpl(database),
        networkInfo: NetworkInfoImpl(InternetConnection()),
        errorReporter: _LogErrorReporter(),
      );
      final result = await repository.syncAll();
      return await result.match(
        (failure) async {
          debugPrint('Background sync failed: ${failure.message}');
          return false;
        },
        (count) async {
          debugPrint('Background sync stored $count products');
          return true;
        },
      );
    } finally {
      await database.close();
    }
  }
}

@pragma('vm:entry-point')
void productSyncCallbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    if (task != AppConstants.backgroundSyncTask) return true;
    return ProductSyncWorker.run();
  });
}

/// Firebase is not initialised in the background isolate, so errors are
/// only logged there.
class _LogErrorReporter implements ErrorReporter {
  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async => debugPrint('[$reason] $error');

  @override
  Future<void> log(String message) async => debugPrint(message);

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  void testCrash() {}
}
