import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/core/utils/formatters.dart';

void main() {
  test('itemCount uses singular for one item', () {
    expect(Formatters.itemCount(1), '1 item');
    expect(Formatters.itemCount(0), '0 items');
    expect(Formatters.itemCount(3), '3 items');
  });
  test('dayLabel names today and yesterday, otherwise shows the date', () {
    final now = DateTime(2026, 11, 28, 9);
    expect(Formatters.dayLabel(DateTime(2026, 11, 28, 23), now: now), 'Today');
    expect(
      Formatters.dayLabel(DateTime(2026, 11, 27, 1), now: now),
      'Yesterday',
    );
    expect(
      Formatters.dayLabel(DateTime(2026, 11, 20), now: now),
      'Fri, 20 Nov 2026',
    );
  });
}
