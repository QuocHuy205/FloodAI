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

/// Tên nguồn dự báo hiển thị cho người dùng, theo trường `source` mà backend trả về.
/// Mã nguồn lạ được giữ nguyên thay vì giả định là GloFAS qua Open-Meteo.
String flowSourceLabel(String source) => switch (source) {
  'OPEN_METEO_GLOFAS' || 'OPEN_METEO' => 'GloFAS qua Open-Meteo',
  'LISFLOOD_LOCAL' => 'LISFLOOD chạy cục bộ, mưa từ Open-Meteo',
  _ => source,
};

const _localEngineLimitations = {
  'LISFLOOD_LOCAL_RUN':
      'Dự báo do mô hình LISFLOOD chạy cục bộ, không phải sản phẩm GloFAS chính thức.',
  'RAINFALL_FORCING_OPEN_METEO_FORECAST':
      'Mưa đầu vào lấy từ dự báo của Open-Meteo.',
  'LISFLOOD_NOT_LOCALLY_CALIBRATED':
      'Chưa hiệu chỉnh và chưa kiểm định với số đo thực, có thể lệch so với thực tế.',
};

/// Các giới hạn người dùng cần biết khi dự báo đến từ mô hình chạy cục bộ. Các mã giới hạn khác của
/// backend (đã được mô tả bằng chữ cố định trên màn hình) không hiển thị lặp lại.
List<String> flowLocalLimitations(FlowForecast forecast) {
  final codes = <String>{
    ...forecast.limitations,
    ...?(forecast.quality?['limitations'] as List?)?.whereType<String>(),
  };
  return [
    for (final code in codes)
      if (_localEngineLimitations[code] case final text?) text,
  ];
}
