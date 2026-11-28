import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/core/utils/formatters.dart';

void main() {
  test('itemCount uses singular for one item', () {
    expect(Formatters.itemCount(1), '1 item');
    expect(Formatters.itemCount(0), '0 items');
    expect(Formatters.itemCount(3), '3 items');
  });
}
