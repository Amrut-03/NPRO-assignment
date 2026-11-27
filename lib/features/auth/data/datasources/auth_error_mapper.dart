/// Maps Firebase Auth error codes to messages a shop owner understands.
abstract final class AuthErrorMapper {
  static String message(String code) => switch (code) {
    'invalid-email' => 'The email address is not valid.',
    'user-disabled' => 'This account has been disabled. Contact support.',
    'user-not-found' => 'No account found with this email.',
    'wrong-password' => 'Incorrect password. Please try again.',
    'invalid-credential' ||
    'INVALID_LOGIN_CREDENTIALS' => 'Incorrect email or password.',
    'email-already-in-use' => 'An account already exists with this email.',
    'weak-password' => 'Password is too weak. Use at least 6 characters.',
    'operation-not-allowed' =>
      'Email/password sign-in is not enabled for this app.',
    'too-many-requests' =>
      'Too many attempts. Please wait a few minutes and try again.',
    'network-request-failed' =>
      'No internet connection. Please check your network.',
    'requires-recent-login' => 'Please sign in again to continue.',
    _ => 'Authentication failed. Please try again.',
  };
}
