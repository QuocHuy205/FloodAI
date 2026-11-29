import '../../../core/network/json.dart';

String flowCode(String value) {
  if (!RegExp(r'^[a-z0-9]+(?:_[a-z0-9]+)*$').hasMatch(value)) {
    throw const FormatException('Invalid registry code');
  }
  return value;
}

class FlowBasin {
  FlowBasin.fromJson(Json j)
    : code = flowCode(j.text('code')),
      name = j.text('name'),
      description = j.text('description'),
      status = j.text('status'),
      availability = j.text('forecastAvailability');
  final String code, name, description, status, availability;
}

class FlowLocation {
  FlowLocation.fromJson(Json j)
    : code = flowCode(j.text('code')),
      name = j.text('name'),
      basinCode = flowCode(j.text('basinCode')),
      branchCode = j.text('riverBranchCode'),
      status = j.text('status'),
      provider = j.text('provider'),
      modelVersion = j.text('modelVersion'),
      gridStatus = j.text('gridVerificationStatus'),
      thresholdStatus = j.text('thresholdStatus'),
      capabilities = (j['availableCapabilities'] as List).cast<String>();
  final String code,
      name,
      basinCode,
      branchCode,
      status,
      provider,
      modelVersion,
      gridStatus,
      thresholdStatus;
  final List<String> capabilities;
  bool get supported =>
      status == 'ACTIVE' && capabilities.contains('GLOFAS_DIRECT');
}

class FlowDay {
  FlowDay.fromJson(Json j)
    : date = j.text('targetDateUtc'),
      discharge = j.number('dischargeM3s'),
      signal = j.text('flowSignal'),
      signalLabel = j.text('flowSignalLabel');
  final String date, signal, signalLabel;
  final double discharge;
}

class FlowForecast {
  FlowForecast.fromJson(Json j)
    : code = flowCode(j.text('stationCode')),
      name = j.text('stationName'),
      basinCode = flowCode(j.text('basinCode')),
      source = j.text('source'),
      sourceUrl = j.text('sourceUrl'),
      unit = j.text('dischargeUnit'),
      dayBasis = j.text('dayBasis'),
      modelVersion = j.text('modelVersion'),
      fetchedAt = j.instant('fetchedAt'),
      days = j['dailyForecasts'] == null
          ? []
          : objects(j['dailyForecasts'], FlowDay.fromJson),
      summary = j['summary'] == null ? null : object(j['summary']),
      quality = j['dataQuality'] == null ? null : object(j['dataQuality']),
      limitations = (j['limitations'] as List).cast<String>(),
      official = j.boolean('isOfficialFloodWarning') {
    if (days.any((d) => !d.discharge.isFinite || d.discharge < 0) ||
        days.map((d) => d.date).toSet().length != days.length) {
      throw const FormatException('Invalid daily flow');
    }
    if (unit != 'm3/s' || dayBasis != 'GMT_PROVIDER_DAILY_LABEL' || official) {
      throw const FormatException('Unsupported flow basis or warning contract');
    }
    if (summary case final value?) {
      value.text('summaryMessage');
      value.text('overallFlowSignal');
      final peak = value.optionalNumber('peakDischargeM3s');
      if (peak != null && (!peak.isFinite || peak < 0)) {
        throw const FormatException('Invalid peak flow');
      }
    }
    if (quality case final value?) {
      value.text('status');
      value.boolean('isStale');
    }
    // Preserve dates as UTC calendar dates, never shift them to the phone zone.
    for (final day in days) {
      final date = DateTime.tryParse('${day.date}T00:00:00Z');
      if (date == null || date.toIso8601String().substring(0, 10) != day.date) {
        throw const FormatException('Invalid UTC date');
      }
    }
  }
  final String code,
      name,
      basinCode,
      source,
      sourceUrl,
      unit,
      dayBasis,
      modelVersion;
  final DateTime fetchedAt;
  final List<FlowDay> days;
  final Json? summary, quality;
  final List<String> limitations;
  final bool official;
  bool get stale => quality?['isStale'] == true;
}

class FlowFollow {
  FlowFollow.fromJson(Json j)
    : type = j.text('targetType'),
      code = j.text('targetCode'),
      name = j.optionalText('displayName'),
      available = j.boolean('available');
  final String type, code;
  final String? name;
  final bool available;
  String get key => '$type/$code';
}

String flowStatus(String value) => switch (value) {
  'ACTIVE' => 'Đang hỗ trợ',
  'DRAFT' => 'Bản nháp',
  'PROBING' => 'Đang khảo sát',
  'PENDING_VERIFICATION' => 'Chờ xác minh',
  'UNSUPPORTED' || 'NOT_SUPPORTED' => 'Chưa hỗ trợ',
  'DISABLED' => 'Đã tắt',
  'CANDIDATE' => 'Lưu vực đề xuất',
  'UNMAPPED' => 'Chưa có liên kết lưu vực',
  'VERIFIED_REFERENCE_ASSOCIATION' => 'Đã có liên kết tham chiếu địa lý',
  'VALID' => 'Dữ liệu hợp lệ',
  'STALE' => 'Dữ liệu cũ',
  'UNAVAILABLE' => 'Chưa có dữ liệu',
  'NORMAL' => 'Trong khoảng thông thường',
  'HIGH_FLOW' => 'Dòng chảy cao so với lịch sử mô hình',
  'EXTREME_FLOW' => 'Dòng chảy rất cao so với lịch sử mô hình',
  _ => value,
};
