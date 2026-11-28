import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../domain/entities/order.dart';

/// Maps an [Order] to and from a Firestore document in `orders/{orderId}`.
abstract final class OrderModel {
  static Map<String, dynamic> toFirestore(Order order) => {
    'orderId': order.id,
    'userId': order.userId,
    'customerName': order.customerName,
    'items': [
      for (final item in order.items)
        {
          'productId': item.productId,
          'title': item.title,
          'price': item.price,
          'quantity': item.quantity,
          'thumbnail': item.thumbnail,
          'lineTotal': item.lineTotal,
        },
    ],
    'totalQuantity': order.totalQuantity,
    'totalAmount': order.totalAmount,
    'status': order.status.name,
    // Server time is the source of truth; the client time keeps ordering
    // stable while an offline order has not reached the server yet.
    'createdAt': FieldValue.serverTimestamp(),
    'clientCreatedAt': Timestamp.fromDate(order.createdAt),
  };

  static Order fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    // Show when the sale was made on the device. For an order placed offline
    // the server `createdAt` is the upload time, which can be much later.
    // The history query is also ordered by `clientCreatedAt`.
    final created =
        (data['clientCreatedAt'] as Timestamp?) ??
        (data['createdAt'] as Timestamp?);
    final items = (data['items'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (m) => OrderItem(
            productId: (m['productId'] as num).toInt(),
            title: m['title'] as String? ?? '',
            price: (m['price'] as num? ?? 0).toDouble(),
            quantity: (m['quantity'] as num? ?? 0).toInt(),
            thumbnail: m['thumbnail'] as String? ?? '',
          ),
        )
        .toList();

    return Order(
      id: data['orderId'] as String? ?? doc.id,
      userId: data['userId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      items: items,
      totalAmount: (data['totalAmount'] as num? ?? 0).toDouble(),
      totalQuantity: (data['totalQuantity'] as num? ?? 0).toInt(),
      createdAt: created?.toDate() ?? DateTime.now(),
      status: OrderStatus.fromName(data['status'] as String?),
      isSynced: !doc.metadata.hasPendingWrites,
    );
  }
}
