import 'package:flutter/material.dart' show DateUtils;
import 'package:intl/intl.dart';

abstract final class Formatters {
  static final _currency = NumberFormat.currency(
    symbol: r'$',
    decimalDigits: 2,
  );
  static final _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final _time = DateFormat('hh:mm a');
  static final _day = DateFormat('EEE, dd MMM yyyy');

  static String currency(num value) => _currency.format(value);

  static String dateTime(DateTime value) => _dateTime.format(value);

  static String time(DateTime value) => _time.format(value);

  /// `Today`, `Yesterday` or a full date, for grouping lists by day.
  static String dayLabel(DateTime value, {DateTime? now}) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final day = DateUtils.dateOnly(value);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return _day.format(value);
  }

  /// `1 item`, `3 items`.
  static String itemCount(int count) =>
      '$count ${count == 1 ? 'item' : 'items'}';

  static String capitalize(String value) => value.isEmpty
      ? value
      : value
            .split(RegExp('[-_ ]'))
            .map(
              (w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}',
            )
            .join(' ');
}
