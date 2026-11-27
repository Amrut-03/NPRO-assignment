abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';

  static const products = '/products';
  static String productDetails(int id) => '/products/$id';

  static const cart = '/cart';
  static const checkout = '/cart/checkout';

  static const orders = '/orders';

  static const profile = '/profile';

  static const authRoutes = {login, register};
}
