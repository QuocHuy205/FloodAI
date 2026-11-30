import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/flow/models/flow.dart';
import 'package:flood_ai/features/flow/models/flow_warning.dart';

FlowReference reference(double? p90, double? p95, double? p99) =>
    FlowReference.fromJson({'p90M3s': p90, 'p95M3s': p95, 'p99M3s': p99});
void main() {
  test('1000 has a different highest reached level for each point', () {
    final nongSon = FlowWarningAssessment.assess(
      1000,
      reference(516.61, 875.6969999999989, 2217.9786999999865),
    );
    final thanhMy = FlowWarningAssessment.assess(
      1000,
      reference(206.34599999999992, 337.84, 880.3341999999989),
    );
    expect(nongSon.level, 2);
    expect(nongSon.excess, closeTo(124.303, 1e-6));
    expect(nongSon.percent, closeTo(14.19475, .001));
    expect(thanhMy.level, 3);
    expect(thanhMy.excess, closeTo(119.6658, 1e-6));
    expect(thanhMy.percent, closeTo(13.59322, .001));
  });
  test(
    'threshold boundaries select highest reached, and below-first keeps distance',
    () {
      final r = reference(100, 200, 300);
      for (final pair in [
        (99.0, 0),
        (100.0, 1),
        (199.0, 1),
        (200.0, 2),
        (299.0, 2),
        (300.0, 3),
        (301.0, 3),
      ]) {
        final value = FlowWarningAssessment.assess(pair.$1, r);
        expect(value.level, pair.$2);
      }
      final reached = FlowWarningAssessment.assess(200, r);
      expect(reached.excess, 0);
      expect(reached.percent, 0);
      expect(FlowWarningAssessment.assess(99, r).distanceToFirst, 1);
    },
  );
  test('missing or invalid values do not become level zero', () {
    for (final q in [null, double.nan, double.infinity, -1.0]) {
      expect(
        FlowWarningAssessment.assess(q, reference(100, 200, 300)).level,
        isNull,
      );
    }
    for (final r in [
      null,
      reference(null, 200, 300),
      reference(100, null, 300),
      reference(300, 200, 100),
      reference(100, double.nan, 300),
    ]) {
      expect(FlowWarningAssessment.assess(1000, r).level, isNull);
    }
    final zero = FlowWarningAssessment.assess(0, reference(100, 200, 300));
    expect(zero.level, 0);
    expect(zero.distanceToFirst, 100);
  });
  test('zero threshold never divides by zero or invents a percentage', () {
    final r = reference(0, 100, 200);
    final reached = FlowWarningAssessment.assess(0, r);
    final exceeded = FlowWarningAssessment.assess(50, r);
    expect(reached.level, 1);
    expect(reached.excess, 0);
    expect(reached.percent, isNull);
    expect(exceeded.level, 1);
    expect(exceeded.excess, 50);
    expect(exceeded.percent, isNull);
    final overflow = FlowWarningAssessment.assess(
      1e308,
      reference(1e-300, 1e-299, 1e-298),
    );
    expect(overflow.percent, isNull);
  });
}
