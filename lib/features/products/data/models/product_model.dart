import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';

import '../../domain/entities/product.dart';

part 'product_model.g.dart';

/// Data model for a product. Knows how to read the API JSON and how to
/// read/write a row of the local `products` table.
@JsonSerializable(createToJson: false)
class ProductModel {
  const ProductModel({
    required this.id,
    required this.title,
    this.description = '',
    this.category = '',
    required this.price,
    this.discountPercentage = 0,
    this.rating = 0,
    this.stock = 0,
    this.thumbnail = '',
    this.images = const [],
    this.brand,
    this.availabilityStatus,
    this.warrantyInformation,
    this.shippingInformation,
    this.returnPolicy,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) =>
      _$ProductModelFromJson(json);

  factory ProductModel.fromDb(Map<String, Object?> row) => ProductModel(
    id: row['id']! as int,
    title: row['title']! as String,
    description: row['description'] as String? ?? '',
    category: row['category'] as String? ?? '',
    price: (row['price']! as num).toDouble(),
    discountPercentage: (row['discount_percentage'] as num? ?? 0).toDouble(),
    rating: (row['rating'] as num? ?? 0).toDouble(),
    stock: row['stock'] as int? ?? 0,
    thumbnail: row['thumbnail'] as String? ?? '',
    images: (jsonDecode(row['images'] as String? ?? '[]') as List)
        .cast<String>(),
    brand: row['brand'] as String?,
    availabilityStatus: row['availability_status'] as String?,
    warrantyInformation: row['warranty_information'] as String?,
    shippingInformation: row['shipping_information'] as String?,
    returnPolicy: row['return_policy'] as String?,
  );

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double discountPercentage;
  final double rating;
  final int stock;
  final String thumbnail;
  final List<String> images;
  final String? brand;
  final String? availabilityStatus;
  final String? warrantyInformation;
  final String? shippingInformation;
  final String? returnPolicy;

  Map<String, Object?> toDb({required int syncedAt}) => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'price': price,
    'discount_percentage': discountPercentage,
    'rating': rating,
    'stock': stock,
    'thumbnail': thumbnail,
    'images': jsonEncode(images),
    'brand': brand,
    'availability_status': availabilityStatus,
    'warranty_information': warrantyInformation,
    'shipping_information': shippingInformation,
    'return_policy': returnPolicy,
    'synced_at': syncedAt,
  };

  Product toEntity() => Product(
    id: id,
    title: title,
    description: description,
    category: category,
    price: price,
    discountPercentage: discountPercentage,
    rating: rating,
    stock: stock,
    thumbnail: thumbnail,
    images: images,
    brand: brand,
    availabilityStatus: availabilityStatus,
    warrantyInformation: warrantyInformation,
    shippingInformation: shippingInformation,
    returnPolicy: returnPolicy,
  );
}

@JsonSerializable(createToJson: false)
class ProductsResponseModel {
  const ProductsResponseModel({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory ProductsResponseModel.fromJson(Map<String, dynamic> json) =>
      _$ProductsResponseModelFromJson(json);

  final List<ProductModel> products;
  final int total;
  final int skip;
  final int limit;

  bool get hasMore => skip + products.length < total;
}
