import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/features/orders/data/models/order_model.dart';

// Firestore snapshots are sealed; a mock is the usual way to unit test the
// mapping without a Firestore instance.
// ignore: subtype_of_sealed_class
class _MockDoc extends Mock implements DocumentSnapshot<Map<String, dynamic>> {}

class _MockMetadata extends Mock implements SnapshotMetadata {}

void main() {
  _MockDoc doc(Map<String, dynamic> data, {bool pending = false}) {
    final metadata = _MockMetadata();
    when(() => metadata.hasPendingWrites).thenReturn(pending);
    final d = _MockDoc();
    when(() => d.id).thenReturn('doc-1');
    when(d.data).thenReturn(data);
    when(() => d.metadata).thenReturn(metadata);
    return d;
  }

  test(
    'an order placed offline keeps the time it was placed on the device',
    () {
      final placedAt = DateTime(2026, 11, 28, 14);
      final uploadedAt = DateTime(2026, 11, 28, 16, 30);

      final order = OrderModel.fromFirestore(
        doc({
          'orderId': 'o1',
          'items': <Map<String, dynamic>>[],
          'clientCreatedAt': Timestamp.fromDate(placedAt),
          'createdAt': Timestamp.fromDate(uploadedAt),
        }),
      );

      expect(order.createdAt, placedAt);
      expect(order.isSynced, isTrue);
    },
  );

  test('falls back to the server time for documents without a client time', () {
    final serverTime = DateTime(2026, 11, 28, 9);

    final order = OrderModel.fromFirestore(
      doc({
        'orderId': 'o2',
        'items': <Map<String, dynamic>>[],
        'createdAt': Timestamp.fromDate(serverTime),
      }, pending: true),
    );

    expect(order.createdAt, serverTime);
    expect(order.isSynced, isFalse);
  });
}
