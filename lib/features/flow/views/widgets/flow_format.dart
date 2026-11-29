import '../../models/flow.dart';
import 'package:intl/intl.dart';

String flowNumber(num? value) => value == null
    ? 'Chưa có dữ liệu'
    : NumberFormat('#,##0.0', 'vi').format(value);
String flowFetched(DateTime value) =>
    "${DateFormat('HH:mm · dd/MM/yyyy').format(value.toUtc().add(const Duration(hours: 7)))} · giờ Việt Nam";

String flowDate(String? value, {bool weekday = false}) {
  if (value == null || value.length != 10) return 'Chưa có dữ liệu';
  final date = DateTime.tryParse('${value}T00:00:00Z');
  if (date == null || date.toIso8601String().substring(0, 10) != value) {
    return 'Chưa có dữ liệu';
  }
  return DateFormat(weekday ? 'EEEE, dd/MM/yyyy' : 'dd/MM', 'vi').format(date);
}

String flowTrend(String? value) => switch (value) {
  'RISING' => 'Xu hướng tăng',
  'FALLING' => 'Xu hướng giảm',
  'STABLE' => 'Tương đối ổn định',
  'FLUCTUATING' => 'Biến động',
  _ => 'Chưa xác định xu hướng',
};
String flowThreshold(FlowDay day) => switch (day.exceededThreshold) {
  'P90' ||
  'P95' ||
  'P99' => 'Đạt hoặc vượt ngưỡng tham chiếu ${day.exceededThreshold}',
  _ =>
    day.signal == 'UNKNOWN'
        ? 'Chưa xác định ngưỡng tham chiếu'
        : 'Không ghi nhận vượt ngưỡng tham chiếu',
};

String flowWeekday(String? value) {
  if (flowDate(value) == 'Chưa có dữ liệu') return '';
  return DateFormat('EEEE', 'vi').format(DateTime.parse('${value}T00:00:00Z'));
}

String? flowPeriodTrend(String? value) => switch (value) {
  'RISING' => 'Xu hướng chung tăng trong kỳ dự báo.',
  'FALLING' => 'Xu hướng chung giảm trong kỳ dự báo.',
  'STABLE' => 'Lượng nước tương đối ổn định trong kỳ dự báo.',
  'FLUCTUATING' => 'Lượng nước có biến động trong kỳ dự báo.',
  _ => null,
};
