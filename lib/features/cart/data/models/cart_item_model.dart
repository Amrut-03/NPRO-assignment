import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';

class CartItemModel {
  const CartItemModel({
    required this.productId,
    required this.title,
    required this.price,
    required this.thumbnail,
    required this.stock,
    required this.quantity,
  });

  factory CartItemModel.fromProduct(Product product, {int quantity = 1}) =>
      CartItemModel(
        productId: product.id,
        title: product.title,
        price: product.price,
        thumbnail: product.thumbnail,
        stock: product.stock,
        quantity: quantity,
      );

  factory CartItemModel.fromDb(Map<String, Object?> row) => CartItemModel(
    productId: row['product_id']! as int,
    title: row['title']! as String,
    price: (row['price']! as num).toDouble(),
    thumbnail: row['thumbnail'] as String? ?? '',
    stock: row['stock'] as int? ?? 0,
    quantity: row['quantity']! as int,
  );

  final int productId;
  final String title;
  final double price;
  final String thumbnail;
  final int stock;
  final int quantity;

  Map<String, Object?> toDb() => {
    'product_id': productId,
    'title': title,
    'price': price,
    'thumbnail': thumbnail,
    'stock': stock,
    'quantity': quantity,
    'added_at': DateTime.now().microsecondsSinceEpoch,
  };

  CartItem toEntity() => CartItem(
    productId: productId,
    title: title,
    price: price,
    thumbnail: thumbnail,
    stock: stock,
    quantity: quantity,
  );
}
