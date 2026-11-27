import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/app_user.dart';
import 'auth_error_mapper.dart';

abstract interface class AuthRemoteDataSource {
  Stream<AppUser?> get authStateChanges;

  AppUser? get currentUser;

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signOut();
}

class FirebaseAuthDataSource implements AuthRemoteDataSource {
  FirebaseAuthDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<AppUser?> get authStateChanges =>
      _auth.userChanges().map((user) => user?.toAppUser());

  @override
  AppUser? get currentUser => _auth.currentUser?.toAppUser();

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        return credential.user!.toAppUser();
      });

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) => _guard(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name);

    // Profile document; also holds FCM tokens for push notifications.
    // Not awaited: Firestore queues the write if the network drops and the
    // account is usable straight away.
    _firestore.collection(FirestoreCollections.users).doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)).ignore();

    return AppUser(uid: user.uid, email: email, displayName: name);
  });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(AuthErrorMapper.message(e.code), code: e.code);
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Firebase error.', code: e.code);
    }
  }
}

extension on User {
  AppUser toAppUser() =>
      AppUser(uid: uid, email: email ?? '', displayName: displayName);
}
