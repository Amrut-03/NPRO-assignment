import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Abstraction over connectivity so repositories can be tested without a
/// real network. It checks actual internet reachability, not only whether
/// Wi-Fi or mobile data is switched on.
abstract interface class NetworkInfo {
  Future<bool> get isConnected;

  Stream<bool> get onStatusChange;
}

class NetworkInfoImpl implements NetworkInfo {
  NetworkInfoImpl(this._connection);

  final InternetConnection _connection;

  @override
  Future<bool> get isConnected => _connection.hasInternetAccess;

  @override
  Stream<bool> get onStatusChange => _connection.onStatusChange
      .map((status) => status == InternetStatus.connected)
      .distinct();
}
