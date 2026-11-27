import 'package:dio/dio.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/product_model.dart';

abstract interface class ProductRemoteDataSource {
  Future<ProductsResponseModel> getProducts({
    required int limit,
    required int skip,
  });

  Future<ProductsResponseModel> searchProducts({
    required String query,
    required int limit,
    required int skip,
  });

  Future<ProductModel> getProductById(int id);

  /// `limit=0` makes dummyjson return the whole catalogue in one response.
  Future<List<ProductModel>> getAllProducts();
}

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  ProductRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<ProductsResponseModel> getProducts({
    required int limit,
    required int skip,
  }) => _getPage(ApiEndpoints.products, {'limit': limit, 'skip': skip});

  @override
  Future<ProductsResponseModel> searchProducts({
    required String query,
    required int limit,
    required int skip,
  }) => _getPage(ApiEndpoints.searchProducts, {
    'q': query,
    'limit': limit,
    'skip': skip,
  });

  @override
  Future<ProductModel> getProductById(int id) async {
    final json = await _get(ApiEndpoints.productById(id));
    return ProductModel.fromJson(json);
  }

  @override
  Future<List<ProductModel>> getAllProducts() async {
    final page = await _getPage(ApiEndpoints.products, {'limit': 0});
    return page.products;
  }

  Future<ProductsResponseModel> _getPage(
    String path,
    Map<String, dynamic> query,
  ) async {
    final json = await _get(path, query);
    return ProductsResponseModel.fromJson(json);
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, dynamic>? query,
  ]) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      final data = response.data;
      if (data == null) throw const ServerException('Empty response.');
      return data;
    } on DioException catch (e) {
      throw mapDioException(e);
    } on TypeError {
      throw const ServerException('Unexpected data format from server.');
    }
  }
}
