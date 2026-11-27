import 'package:equatable/equatable.dart';

class CartItem extends Equatable {
  const CartItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.thumbnail,
    required this.stock,
    required this.quantity,
  });

  final int productId;
  final String title;
  final double price;
  final String thumbnail;
  final int stock;
  final int quantity;

  double get lineTotal => price * quantity;

  bool get canIncrement => stock <= 0 || quantity < stock;

  CartItem copyWith({int? quantity}) => CartItem(
    productId: productId,
    title: title,
    price: price,
    thumbnail: thumbnail,
    stock: stock,
    quantity: quantity ?? this.quantity,
  );

  @override
  List<Object?> get props => [
    productId,
    title,
    price,
    thumbnail,
    stock,
    quantity,
  ];
}

extension CartTotals on List<CartItem> {
  double get totalAmount => fold(0, (sum, item) => sum + item.lineTotal);

  int get totalQuantity => fold(0, (sum, item) => sum + item.quantity);
}
