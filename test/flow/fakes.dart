import 'dart:async';

import 'package:fpdart/fpdart.dart' hide Order;
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/core/network/network_info.dart';
import 'package:npro_smart_retail/core/services/error_reporter.dart';
import 'package:npro_smart_retail/core/services/local_notification_service.dart';
import 'package:npro_smart_retail/core/services/push_notification_service.dart';
import 'package:npro_smart_retail/features/auth/domain/entities/app_user.dart';
import 'package:npro_smart_retail/features/auth/domain/repositories/auth_repository.dart';
import 'package:npro_smart_retail/features/cart/domain/entities/cart_item.dart';
import 'package:npro_smart_retail/features/orders/domain/entities/order.dart';
import 'package:npro_smart_retail/features/orders/domain/repositories/order_repository.dart';
import 'package:npro_smart_retail/features/products/domain/entities/product.dart';
import 'package:npro_smart_retail/features/products/domain/entities/product_page.dart';
import 'package:npro_smart_retail/features/products/domain/repositories/product_repository.dart';

/// In-memory replacements for Firebase and the REST API, used by the UI flow
/// tests so they run fast and without network access.

const testEmail = 'owner@npro.in';
const testPassword = 'secret123';

class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    if (email != testEmail || password != testPassword) {
      return const Left(AuthFailure('Incorrect email or password.'));
    }
    return Right(_setUser(const AppUser(uid: 'uid-1', email: testEmail)));
  }

  @override
  Future<Either<Failure, AppUser>> signUp({
    required String name,
    required String email,
    required String password,
  }) async =>
      Right(_setUser(AppUser(uid: 'uid-new', email: email, displayName: name)));

  @override
  Future<Either<Failure, Unit>> signOut() async {
    _user = null;
    _controller.add(null);
    return const Right(unit);
  }

  AppUser _setUser(AppUser user) {
    _user = user;
    _controller.add(user);
    return user;
  }
}

Product fakeProduct(int id) => Product(
  id: id,
  title: 'Product $id',
  description: 'Description of product $id',
  category: id.isEven ? 'groceries' : 'beauty',
  price: 10.0 + id,
  discountPercentage: 10,
  rating: 4.2,
  stock: 10,
  thumbnail: '', // No network images in tests.
  images: const [],
  brand: 'Brand $id',
);

class FakeProductRepository implements ProductRepository {
  final _all = List.generate(45, (i) => fakeProduct(i + 1));

  ProductPage _page(List<Product> source, int limit, int skip) {
    final items = source.skip(skip).take(limit).toList();
    return ProductPage(
      products: items,
      hasMore: skip + items.length < source.length,
      fromCache: false,
    );
  }

  @override
  Future<Either<Failure, ProductPage>> getProducts({
    required int limit,
    required int skip,
  }) async => Right(_page(_all, limit, skip));

  @override
  Future<Either<Failure, ProductPage>> searchProducts({
    required String query,
    required int limit,
    required int skip,
  }) async {
    final q = query.toLowerCase();
    final matches = _all
        .where(
          (p) =>
              p.title.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q),
        )
        .toList();
    return Right(_page(matches, limit, skip));
  }

  @override
  Future<Either<Failure, Product>> getProductById(int id) async =>
      Right(_all.firstWhere((p) => p.id == id));

  @override
  Future<Either<Failure, int>> syncAll() async => Right(_all.length);

  @override
  Future<DateTime?> lastSyncedAt() async => null;
}

class FakeOrderRepository implements OrderRepository {
  final _orders = <Order>[];
  final _controller = StreamController<List<Order>>.broadcast();

  @override
  Future<Either<Failure, Order>> placeOrder({
    required String customerName,
    required List<CartItem> items,
  }) async {
    final order = Order(
      id: 'order${_orders.length + 1}xyz',
      userId: 'uid-1',
      customerName: customerName,
      items: [
        for (final i in items)
          OrderItem(
            productId: i.productId,
            title: i.title,
            price: i.price,
            quantity: i.quantity,
            thumbnail: i.thumbnail,
          ),
      ],
      totalAmount: items.totalAmount,
      totalQuantity: items.totalQuantity,
      createdAt: DateTime(2026, 11, 27, 10),
      status: OrderStatus.placed,
    );
    _orders.insert(0, order);
    _controller.add(List.of(_orders));
    return Right(order);
  }

  @override
  Stream<Either<Failure, List<Order>>> watchOrders() async* {
    yield Right(List.of(_orders));
    yield* _controller.stream.map(Right.new);
  }
}

class FakeNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;

  @override
  Stream<bool> get onStatusChange => const Stream.empty();
}

class FakeErrorReporter implements ErrorReporter {
  @override
  Future<void> log(String message) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  void testCrash() {}
}

class FakeLocalNotificationService implements LocalNotificationService {
  final shown = <String>[];

  @override
  Future<void> initialize({void Function(String? payload)? onTap}) async {}

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async => shown.add(title);
}

class FakePushNotificationService implements PushNotificationService {
  final registered = <String>[];

  @override
  Future<void> initialize({
    required void Function(String route) onNavigate,
  }) async {}

  @override
  Future<void> registerToken(String uid) async => registered.add(uid);

  @override
  Future<void> unregisterToken() async {}
}
