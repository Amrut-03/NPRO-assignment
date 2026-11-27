abstract final class AppConstants {
  static const appName = 'NPRO Smart Retail';

  /// Number of products requested per page.
  static const pageSize = 20;

  static const searchDebounce = Duration(milliseconds: 400);

  static const backgroundSyncTask = 'npro.productSync';
  static const backgroundSyncUniqueName = 'npro-periodic-product-sync';

  static const lastProductSyncKey = 'last_product_sync_at';
}

abstract final class ApiEndpoints {
  static const baseUrl = 'https://dummyjson.com';
  static const products = '/products';
  static const searchProducts = '/products/search';

  static String productById(int id) => '/products/$id';
}

abstract final class FirestoreCollections {
  static const users = 'users';
  static const orders = 'orders';
}
