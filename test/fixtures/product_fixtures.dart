import 'package:npro_smart_retail/features/products/data/models/product_model.dart';
import 'package:npro_smart_retail/features/products/domain/entities/product.dart';

ProductModel productModel(
  int id, {
  String? title,
  String category = 'beauty',
}) => ProductModel(
  id: id,
  title: title ?? 'Product $id',
  description: 'Description $id',
  category: category,
  price: 10.0 + id,
  discountPercentage: 5,
  rating: 4.5,
  stock: 20,
  thumbnail: 'https://cdn.dummyjson.com/$id.png',
  images: ['https://cdn.dummyjson.com/$id-1.png'],
  brand: 'Brand $id',
);

List<ProductModel> productModels(int from, int count) =>
    List.generate(count, (i) => productModel(from + i));

Product product(int id) => productModel(id).toEntity();

List<Product> products(int from, int count) =>
    List.generate(count, (i) => product(from + i));

const sampleProductJson = <String, dynamic>{
  'id': 1,
  'title': 'Essence Mascara Lash Princess',
  'description': 'Popular mascara.',
  'category': 'beauty',
  'price': 9.99,
  'discountPercentage': 7.17,
  'rating': 4.94,
  'stock': 5,
  'tags': ['beauty', 'mascara'],
  'brand': 'Essence',
  'availabilityStatus': 'Low Stock',
  'thumbnail': 'https://cdn.dummyjson.com/thumb.png',
  'images': ['https://cdn.dummyjson.com/1.png'],
};
