import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/auth_usecases.dart';

enum FormStatus { idle, submitting, success, failure }

final class AuthFormState extends Equatable {
  const AuthFormState({this.status = FormStatus.idle, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

/// Handles the login form submission. Field validation happens in the form;
/// this cubit only deals with the request and its result.
class LoginCubit extends Cubit<AuthFormState> {
  LoginCubit(this._signIn) : super(const AuthFormState());

  final SignIn _signIn;

  Future<void> submit({required String email, required String password}) async {
    if (state.isSubmitting) return;
    emit(const AuthFormState(status: FormStatus.submitting));
    final result = await _signIn(
      SignInParams(email: email, password: password),
    );
    emit(
      result.match(
        (f) =>
            AuthFormState(status: FormStatus.failure, errorMessage: f.message),
        (_) => const AuthFormState(status: FormStatus.success),
      ),
    );
  }
}

class RegisterCubit extends Cubit<AuthFormState> {
  RegisterCubit(this._signUp) : super(const AuthFormState());

  final SignUp _signUp;

  Future<void> submit({
    required String name,
    required String email,
    required String password,
  }) async {
    if (state.isSubmitting) return;
    emit(const AuthFormState(status: FormStatus.submitting));
    final result = await _signUp(
      SignUpParams(name: name, email: email, password: password),
    );
    emit(
      result.match(
        (f) =>
            AuthFormState(status: FormStatus.failure, errorMessage: f.message),
        (_) => const AuthFormState(status: FormStatus.success),
      ),
    );
  }
}
