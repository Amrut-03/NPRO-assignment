import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/push_notification_service.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/products/data/background/product_sync_worker.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  _setUpCrashReporting();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await configureDependencies();
  sl<AuthBloc>().add(const AuthSubscriptionRequested());

  final router = sl<AppRouter>().router;
  void openRoute(String? route) {
    if (route != null && route.startsWith('/')) router.go(route);
  }

  runApp(const App());

  // Started after the first frame so permission prompts appear over the UI.
  await sl<LocalNotificationService>().initialize(onTap: openRoute);
  unawaited(sl<PushNotificationService>().initialize(onNavigate: openRoute));
  unawaited(_scheduleBackgroundSync());
}

/// Sends every uncaught error to Crashlytics.
void _setUpCrashReporting() {
  final crashlytics = FirebaseCrashlytics.instance;

  // Errors thrown by the Flutter framework (build, layout, paint...).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashlytics.recordFlutterFatalError(details);
  };

  // Uncaught async errors outside the Flutter framework.
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  unawaited(
    crashlytics.setCustomKey('build_mode', kReleaseMode ? 'release' : 'debug'),
  );
}

Future<void> _scheduleBackgroundSync() async {
  try {
    await ProductSyncWorker.schedule();
  } catch (e, st) {
    await FirebaseCrashlytics.instance.recordError(
      e,
      st,
      reason: 'schedule background sync',
    );
  }
}
