import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as database;
import 'package:timezone/timezone.dart' as tz;

/// Formatting follows the response timezone, never the device's current zone.
abstract final class WeatherFormat {
  static bool _ready = false;
  static DateTime local(DateTime instant, String zone) =>
      tryLocal(instant, zone) ?? instant.toUtc();
  static DateTime? tryLocal(DateTime instant, String zone) {
    if (!_ready) {
      database.initializeTimeZones();
      _ready = true;
    }
    try {
      return tz.TZDateTime.from(instant, tz.getLocation(zone));
    } on tz.LocationNotFoundException {
      return null;
    }
  }

  static String clock(DateTime instant, String zone) {
    final time = local(instant, zone);
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  static String timestamp(DateTime instant, String zone) {
    final time = local(instant, zone);
    return '${clock(instant, zone)} · ${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
  }

  static String dateKey(DateTime instant, String zone) {
    final time = local(instant, zone);
    return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
  }

  static String day(String date, DateTime now, String zone) {
    if (date == dateKey(now, zone)) return 'Hôm nay';
    final value = DateTime.parse(date);
    const days = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];
    return days[value.weekday - 1];
  }

  static String number(double? value, {String unit = '', int decimals = 0}) =>
      value == null
      ? 'Chưa có dữ liệu'
      : '${NumberFormat.decimalPatternDigits(locale: 'vi', decimalDigits: decimals).format(value)}$unit';
  static String temperature(double? value) =>
      value == null ? '—' : number(value, unit: '°');
}
