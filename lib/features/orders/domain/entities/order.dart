import 'package:equatable/equatable.dart';

enum OrderStatus {
  placed('Placed'),
  processing('Processing'),
  shipped('Shipped'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const OrderStatus(this.label);

  final String label;

  static OrderStatus fromName(String? name) => OrderStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => OrderStatus.placed,
  );
}

class OrderItem extends Equatable {
  const OrderItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.quantity,
    required this.thumbnail,
  });

  final int productId;
  final String title;
  final double price;
  final int quantity;
  final String thumbnail;

  double get lineTotal => price * quantity;

  @override
  List<Object?> get props => [productId, title, price, quantity, thumbnail];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.items,
    required this.totalAmount,
    required this.totalQuantity,
    required this.createdAt,
    required this.status,
    this.isSynced = true,
  });

  final String id;
  final String userId;
  final String customerName;
  final List<OrderItem> items;
  final double totalAmount;
  final int totalQuantity;
  final DateTime createdAt;
  final OrderStatus status;

  /// `false` while the order is only saved locally by Firestore and waiting
  /// to be uploaded (placed while offline).
  final bool isSynced;

  String get shortId =>
      id.length <= 8 ? id.toUpperCase() : id.substring(0, 8).toUpperCase();

  @override
  List<Object?> get props => [
    id,
    userId,
    customerName,
    items,
    totalAmount,
    totalQuantity,
    createdAt,
    status,
    isSynced,
  ];
}
