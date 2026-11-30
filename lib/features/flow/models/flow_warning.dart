import 'flow.dart';

/// App flow classification from the selected point's own reference values.
class FlowWarningAssessment {
  const FlowWarningAssessment._(
    this.level,
    this.threshold,
    this.excess,
    this.percent,
    this.distanceToFirst,
  );
  factory FlowWarningAssessment.assess(
    double? discharge,
    FlowReference? reference,
  ) {
    final values = reference?.values;
    if (discharge == null ||
        !discharge.isFinite ||
        discharge < 0 ||
        values?.length != 3) {
      return const FlowWarningAssessment._(null, null, null, null, null);
    }
    final thresholds = [values!['P90']!, values['P95']!, values['P99']!];
    for (var i = 2; i >= 0; i--) {
      final threshold = thresholds[i];
      if (discharge >= threshold) {
        final excess = discharge - threshold;
        final ratio = threshold > 0 ? excess / threshold * 100 : null;
        return FlowWarningAssessment._(
          i + 1,
          threshold,
          excess,
          ratio != null && ratio.isFinite ? ratio : null,
          null,
        );
      }
    }
    return FlowWarningAssessment._(
      0,
      null,
      null,
      null,
      thresholds.first - discharge,
    );
  }
  final int? level;
  final double? threshold, excess, percent, distanceToFirst;
  bool get reached => level != null && level! > 0;
  String get label => switch (level) {
    0 => 'Chưa chạm ngưỡng cảnh báo lưu lượng',
    1 => 'Mức 1 — Lưu lượng cao hơn thường thấy',
    2 => 'Mức 2 — Lưu lượng cao',
    3 => 'Mức 3 — Lưu lượng rất cao',
    _ => 'Chưa đủ thông tin',
  };
}
