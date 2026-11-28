import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_flow.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('login -> browse -> cart -> checkout -> order history', (
    tester,
  ) async {
    final notifications = await setUpFakeApp(databaseFactoryFfiNoIsolate);
    await runSalesFlow(tester, notifications);
  });
}
