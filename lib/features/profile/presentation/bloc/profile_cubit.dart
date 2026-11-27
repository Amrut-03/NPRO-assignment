import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/error_reporter.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../../products/domain/usecases/product_usecases.dart';

final class ProfileState extends Equatable {
  const ProfileState({
    this.lastSyncedAt,
    this.isSyncing = false,
    this.isLoggingOut = false,
    this.message,
  });

  final DateTime? lastSyncedAt;
  final bool isSyncing;
  final bool isLoggingOut;
  final String? message;

  ProfileState copyWith({
    DateTime? lastSyncedAt,
    bool? isSyncing,
    bool? isLoggingOut,
    String? message,
  }) => ProfileState(
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    isSyncing: isSyncing ?? this.isSyncing,
    isLoggingOut: isLoggingOut ?? this.isLoggingOut,
    message: message,
  );

  @override
  List<Object?> get props => [lastSyncedAt, isSyncing, isLoggingOut, message];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required ProductRepository productRepository,
    required SyncProducts syncProducts,
    required SignOut signOut,
    required PushNotificationService push,
    required ErrorReporter errorReporter,
  }) : _productRepository = productRepository,
       _syncProducts = syncProducts,
       _signOut = signOut,
       _push = push,
       _errorReporter = errorReporter,
       super(const ProfileState());

  final ProductRepository _productRepository;
  final SyncProducts _syncProducts;
  final SignOut _signOut;
  final PushNotificationService _push;
  final ErrorReporter _errorReporter;

  Future<void> load() async {
    final last = await _productRepository.lastSyncedAt();
    emit(state.copyWith(lastSyncedAt: last));
  }

  Future<void> syncNow() async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true));
    final result = await _syncProducts(const NoParams());
    final last = await _productRepository.lastSyncedAt();
    emit(
      state.copyWith(
        isSyncing: false,
        lastSyncedAt: last,
        message: result.match(
          (f) => f.message,
          (count) => '$count products synced',
        ),
      ),
    );
  }

  Future<void> logout() async {
    if (state.isLoggingOut) return;
    emit(state.copyWith(isLoggingOut: true));
    // Remove this device's push token while still authenticated.
    await _push.unregisterToken();
    final result = await _signOut(const NoParams());
    result.match(
      (f) => emit(state.copyWith(isLoggingOut: false, message: f.message)),
      (_) {}, // AuthBloc reacts to the auth stream and the router redirects.
    );
  }

  /// Sends a handled (non-fatal) error to Crashlytics.
  Future<void> sendTestError() async {
    try {
      throw StateError('Test non-fatal error from Profile screen');
    } catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'manual test');
    }
    emit(state.copyWith(message: 'Non-fatal error sent to Crashlytics'));
  }

  void sendTestCrash() => _errorReporter.testCrash();
}
