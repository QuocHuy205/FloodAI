import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/features/flow/models/flow.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_chart.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_day_detail.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_forecast_content.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_format.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_water_level.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_warning_card.dart';
import 'support/flow_fixtures.dart';

Future<void> screenshot(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_FLOW')) return;
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject() as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/ui-check/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi');
    await (FontLoader('BeVietnamPro')
          ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test('reference values, calendar days and Vietnam time stay faithful', () {
    expect(
      FlowReference.fromJson({
        'p90M3s': 0,
        'p95M3s': 10,
        'p99M3s': 20,
      }).values['P90'],
      0,
    );
    expect(
      FlowReference.fromJson({'p90M3s': 20, 'p95M3s': 10}).values,
      isEmpty,
    );
    expect(FlowReference.fromJson({'p90M3s': double.nan}).values, isEmpty);
    expect(flowDate('2026-11-30', weekday: true), contains('Thứ Hai'));
    expect(flowDate('2026-02-30'), 'Chưa có dữ liệu');
    expect(
      flowFetched(DateTime.parse('2026-11-29T20:00:00Z')),
      contains('03:00 · 30/11/2026'),
    );
    expect(flowPeriodTrend('UNKNOWN'), isNull);
    final missing = FlowDay.fromJson({
      'targetDateUtc': '2026-11-29',
      'dischargeM3s': null,
      'flowSignal': 'HIGH_FLOW',
      'flowSignalLabel': 'Không dùng khi thiếu số liệu',
    });
    expect(missing.discharge, isNull);
    expect(flowLevel(missing), isNull);
    final unknown = FlowDay.fromJson({
      'targetDateUtc': '2026-11-29',
      'dischargeM3s': 0,
      'flowSignal': 'UNKNOWN',
      'flowSignalLabel': 'Chưa rõ',
    });
    expect(flowLevelLabel(unknown), 'Chưa đủ thông tin');
  });
  testWidgets(
    'compact chart shows and selects the last day at 320 logical pixels',
    (tester) async {
      final data = FlowForecast.fromJson(flowForecastJson());
      final plot = find.byKey(const ValueKey('flow-interactive-plot'));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 288,
                child: FlowChart(
                  compact: true,
                  days: data.days,
                  selectedDate: data.days.first.date,
                  showComparisons: true,
                  reference: data.reference,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(plot).width, 288);
      await tester.tapAt(tester.getTopRight(plot) + const Offset(-21, 130));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FluidChartTooltip>(find.byType(FluidChartTooltip)).day,
        same(data.days.last),
      );
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('flow-day-7')))
            .selected,
        true,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'selection synchronizes chart, bar, detail and comparison switch',
    (tester) async {
      final data = FlowForecast.fromJson(flowForecastJson());
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FlowChart(
                days: data.days,
                reference: data.reference,
                peakDate: '2026-12-06',
              ),
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('flow-day-7')))
            .selected,
        true,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('flow-day-0')));
      await tester.tap(find.byKey(const ValueKey('flow-day-0')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FlowLevelBar>(find.byType(FlowLevelBar)).day.date,
        '2026-11-29',
      );
      expect(
        tester.widget<FlowDayDetail>(find.byType(FlowDayDetail)).day.date,
        '2026-11-29',
      );
      final plot = find.byKey(const ValueKey('flow-interactive-plot'));
      await tester.ensureVisible(plot);
      await tester.tapAt(tester.getTopLeft(plot) + const Offset(56, 120));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('flow-day-0')))
            .selected,
        true,
      );
      await tester.ensureVisible(find.text('Hiểu các mức màu'));
      await tester.tap(find.text('Hiểu các mức màu'));
      await tester.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('flow-comparisons'));
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, true);
      expect(find.textContaining('P90'), findsNothing);
      expect(find.textContaining('P95'), findsNothing);
      expect(find.textContaining('phân vị'), findsNothing);
      expect(find.textContaining('Mức cao: 155,0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'new river layout has no alert inference and remains readable with large text',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      Future<void> mount(double scale, bool stale) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: RepaintBoundary(
                  key: key,
                  child: ColoredBox(
                    color: AppColors.background,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: FlowForecastContent(
                        data: FlowForecast.fromJson(
                          flowForecastJson('nong_son', stale),
                        ),
                        basinName: 'Vu Gia – Thu Bồn',
                        onRefresh: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await mount(1, false);
      expect(find.text('Ngày đáng chú ý nhất'), findsOneWidget);
      expect(find.text('Mức cảnh báo lưu lượng của app'), findsOneWidget);
      expect(find.textContaining('BĐ I'), findsNothing);
      expect(find.text('Mực nước & mức báo động'), findsNothing);
      await screenshot(tester, key, 'river-flow-warning');
      await tester.ensureVisible(
        find.byKey(const ValueKey('flow-interactive-plot')),
      );
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'river-chart');
      await tester.ensureVisible(find.byKey(const ValueKey('flow-day-5')));
      await tester.tap(find.byKey(const ValueKey('flow-day-5')));
      await tester.pumpAndSettle();
      expect(find.text('Ngày đáng chú ý nhất'), findsOneWidget);
      expect(
        tester.widget<FlowDayDetail>(find.byType(FlowDayDetail)).day.date,
        '2026-12-04',
      );
      expect(
        tester.widget<FlowWarningCard>(find.byType(FlowWarningCard)).day!.date,
        '2026-12-04',
      );
      expect(
        tester
            .widget<FlowWarningCard>(find.byType(FlowWarningCard))
            .assessment
            .excess,
        0,
      );
      await tester.ensureVisible(find.byType(FlowWarningCard));
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'river-flow-warning-selected');
      await tester.ensureVisible(find.byType(FlowDayDetail));
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'river-selected-day');
      await tester.ensureVisible(find.text('Vì sao ngày này đáng chú ý?'));
      await tester.tap(find.text('Vì sao ngày này đáng chú ý?'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('flow-comparisons')),
      );
      await tester.tap(find.byKey(const ValueKey('flow-comparisons')));
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'river-explanation');
      await mount(1.6, true);
      expect(find.text('Dữ liệu cũ'), findsOneWidget);
      await tester.ensureVisible(find.byType(FlowLevelBar));
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'river-large-text');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'missing discharge stays a gap, zero stays zero and unavailable reference hides pointer',
    (tester) async {
      final data = FlowForecast.fromJson({
        ...flowForecastJson(),
        'flowRiskReference': null,
        'dailyForecasts': [
          {
            'targetDateUtc': '2026-11-29',
            'dischargeM3s': 0,
            'flowSignal': 'UNKNOWN',
            'flowSignalLabel': 'Chưa rõ',
          },
          {
            'targetDateUtc': '2026-11-30',
            'dischargeM3s': null,
            'flowSignal': 'UNKNOWN',
            'flowSignalLabel': 'Chưa rõ',
          },
          {
            'targetDateUtc': '2026-12-01',
            'dischargeM3s': 10,
            'flowSignal': 'UNKNOWN',
            'flowSignalLabel': 'Chưa rõ',
          },
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SingleChildScrollView(child: FlowChart(days: data.days)),
          ),
        ),
      );
      expect(find.text('0,0 m³/s'), findsOneWidget);
      expect(
        tester.widget<FlowLevelBar>(find.byType(FlowLevelBar)).position,
        isNull,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('flow-day-1')));
      await tester.tap(find.byKey(const ValueKey('flow-day-1')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có thông tin'), findsOneWidget);
      expect(find.text('Chưa đủ thông tin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'water-level variants are explicitly illustrative and preserve reached versus exceeded',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      for (final value in [10.0, 11.0, 11.4, 13.0, 13.4, 15.0, 15.4]) {
        final data = WaterLevelPresentation(
          station: 'Trạm minh họa',
          datum: 'Hệ cao độ minh họa',
          source: 'Nguồn minh họa',
          at: DateTime.utc(2026, 11, 30),
          metres: value,
          thresholds: [11, 13, 15],
          forecast: true,
          illustration: true,
        );
        if (value == 13) expect(data.headline, 'Dự kiến đạt báo động II');
        if (value == 13.4) expect(data.headline, 'Dự kiến vượt báo động II');
        if (value == 15.4) expect(data.headline, 'Dự kiến trên báo động III');
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: AppColors.background,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        FlowWaterPriority(data: data, flowPeak: 2500),
                        const SizedBox(height: 16),
                        FlowWaterLevelCard(data: data, compact: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Minh họa'), findsNWidgets(2));
        expect(find.textContaining('IV'), findsNothing);
        await screenshot(
          tester,
          key,
          'river-water-${value.toString().replaceAll('.', '-')}',
        );
        expect(tester.takeException(), isNull);
      }
      final reading = WaterLevelPresentation(
        station: 'Trạm minh họa',
        datum: 'Cùng hệ cao độ minh họa',
        source: 'Nguồn minh họa',
        at: DateTime.utc(2026, 11, 29, 9),
        metres: 13.4,
        thresholds: [11, 13, 15],
        forecast: false,
        illustration: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: AppColors.background,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FlowWaterLevelCard(data: reading),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Mực nước ghi nhận lúc'), findsOneWidget);
      expect(find.textContaining('Dự kiến'), findsNothing);
      await screenshot(tester, key, 'river-water-observed');
    },
  );
}
