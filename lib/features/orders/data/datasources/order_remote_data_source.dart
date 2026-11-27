import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/order.dart';
import '../models/order_model.dart';

abstract interface class OrderRemoteDataSource {
  /// Generates a new Firestore document id for an order.
  String newOrderId();

  /// Writes the order. When [waitForServer] is false the write is only
  /// queued locally (offline) and uploaded by Firestore later.
  Future<void> createOrder(Order order, {required bool waitForServer});

  Stream<List<Order>> watchOrders(String userId);
}

class FirestoreOrderDataSource implements OrderRemoteDataSource {
  FirestoreOrderDataSource(this._firestore, {this.onBackgroundError});

  final FirebaseFirestore _firestore;

  /// Reports failures of writes that were not awaited.
  final void Function(Object error, StackTrace stackTrace)? onBackgroundError;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection(FirestoreCollections.orders);

  @override
  String newOrderId() => _orders.doc().id;

  @override
  Future<void> createOrder(Order order, {required bool waitForServer}) async {
    final write = _orders.doc(order.id).set(OrderModel.toFirestore(order));

    if (!waitForServer) {
      // Firestore keeps the write in its local cache and syncs it when the
      // device reconnects. The future only completes after the server ack.
      unawaited(
        write.catchError((Object e, StackTrace st) {
          onBackgroundError?.call(e, st);
        }),
      );
      return;
    }

    try {
      await write.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      // Slow network: the order is already in the local cache and will be
      // uploaded automatically, so this is not a failure.
      return;
    } on FirebaseException catch (e) {
      throw FirestoreException(_message(e.code), code: e.code);
    }
  }

  @override
  Stream<List<Order>> watchOrders(String userId) {
    return _orders
        // The filter on userId matches the security rule, so a user can only
        // ever query their own orders.
        .where('userId', isEqualTo: userId)
        .orderBy('clientCreatedAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(OrderModel.fromFirestore).toList())
        .handleError((Object e) {
          if (e is FirebaseException) {
            throw FirestoreException(_message(e.code), code: e.code);
          }
          throw e;
        });
  }

  static String _message(String code) => switch (code) {
    'permission-denied' => 'You do not have permission to access these orders.',
    'unavailable' =>
      'Order service is unavailable. Changes will sync when you are online.',
    'unauthenticated' => 'Your session expired. Please sign in again.',
    'failed-precondition' =>
      'Order history is being prepared. Please try again in a minute.',
    'resource-exhausted' => 'Too many requests. Please try again shortly.',
    'deadline-exceeded' => 'The request timed out. Please try again.',
    _ => 'Something went wrong with orders. Please try again.',
  };
}
