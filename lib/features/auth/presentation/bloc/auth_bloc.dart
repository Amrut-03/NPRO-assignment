import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/auth_usecases.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide session state. The router listens to this bloc to decide whether
/// to show the auth screens or the main app.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required WatchAuthState watchAuthState, required SignOut signOut})
    : _watchAuthState = watchAuthState,
      _signOut = signOut,
      super(const AuthState.unknown()) {
    on<AuthSubscriptionRequested>(_onSubscriptionRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final WatchAuthState _watchAuthState;
  final SignOut _signOut;

  Future<void> _onSubscriptionRequested(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) {
    return emit.forEach<AppUser?>(
      _watchAuthState(const NoParams()),
      onData: (user) => user == null
          ? const AuthState.unauthenticated()
          : AuthState.authenticated(user),
      onError: (_, _) => const AuthState.unauthenticated(),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _signOut(const NoParams());
    result.match(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {}, // The auth stream emits `null`, which updates the state.
    );
  }
}
