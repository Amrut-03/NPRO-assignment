import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  const AppUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;

  String get name => (displayName?.trim().isNotEmpty ?? false)
      ? displayName!.trim()
      : email.split('@').first;

  @override
  List<Object?> get props => [uid, email, displayName];
}
