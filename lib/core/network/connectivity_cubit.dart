import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'network_info.dart';

enum ConnectivityStatus { unknown, online, offline }

/// App-wide connectivity state used for the offline banner and for
/// refreshing data automatically when the connection comes back.
class ConnectivityCubit extends Cubit<ConnectivityStatus> {
  ConnectivityCubit(this._networkInfo) : super(ConnectivityStatus.unknown) {
    _subscription = _networkInfo.onStatusChange.listen(
      (connected) => emit(
        connected ? ConnectivityStatus.online : ConnectivityStatus.offline,
      ),
    );
    unawaited(_checkNow());
  }

  final NetworkInfo _networkInfo;
  late final StreamSubscription<bool> _subscription;

  Future<void> _checkNow() async {
    final connected = await _networkInfo.isConnected;
    if (!isClosed) {
      emit(connected ? ConnectivityStatus.online : ConnectivityStatus.offline);
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
