import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../models/weather.dart';
import '../presentation/weather_condition.dart';
import '../presentation/weather_format.dart';
import '../view_models/weather_location_view_model.dart';
import '../view_models/weather_view_model.dart';
import 'widgets/fluid_hourly_forecast.dart';
import 'widgets/fluid_weather_hero.dart';
import 'widgets/fluid_weather_icon.dart';

class FluidWeatherView extends StatelessWidget {
  const FluidWeatherView({
    super.key,
    required this.model,
    required this.location,
    required this.onSelect,
    required this.today,
  });

  final WeatherViewModel model;
  final WeatherLocationViewModel? location;
  final VoidCallback onSelect;
  final DailyWeather? Function() today;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, location]),
    builder: (context, _) {
      final current = model.current;
      final forecast = model.forecast;
      final area = model.area;
      final location = this.location;
      final status = location?.message;
      final busy = model.busy || location?.busy == true;
      final stale = current?.isStale == true || forecast?.isStale == true;
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: FluidContent(
          child: RefreshIndicator(
            onRefresh: model.refresh,
            child: ListView(
              key: const PageStorageKey('fluid-weather-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(
                top: 22,
                bottom: 16,
              ).withBottomInsetOf(context),
              children: [
                if (area == null && !busy)
                  Padding(
                    padding: EdgeInsets.only(
                      top: (MediaQuery.sizeOf(context).height * .18).clamp(
                        32,
                        216,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.wb_cloudy_outlined,
                          size: 57,
                          color: context.sky.primary,
                        ),
                        const SizedBox(height: 18),
                        Semantics(
                          header: true,
                          child: Text(
                            'Thời tiết khu vực',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: MediaQuery.sizeOf(context).width >= 720
                                  ? 48
                                  : 32,
                              letterSpacing: -1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Chọn địa điểm để xem dự báo theo giờ và theo ngày.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              key: const ValueKey('fluid-weather-area'),
                              onPressed: onSelect,
                              icon: const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                              ),
                              label: const Text('Chọn khu vực'),
                            ),
                            if (location != null)
                              OutlinedButton.icon(
                                onPressed: location.useCurrent,
                                icon: const Icon(
                                  Icons.my_location_rounded,
                                  size: 18,
                                ),
                                label: const Text('Dùng vị trí hiện tại'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  )
                else if (current == null && area != null) ...[
                  FluidPageHeader(
                    title: 'Thời tiết',
                    actions: [
                      FluidPickerButton(
                        key: const ValueKey('fluid-weather-area'),
                        onPressed: onSelect,
                        icon: Icons.location_on_outlined,
                        label: area.name,
                      ),
                      if (location != null)
                        FluidIconAction(
                          label: 'Dùng vị trí hiện tại',
                          onPressed: location.busy
                              ? null
                              : () => location.useCurrent(),
                          icon: Icons.my_location_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
                if (busy) ...[
                  const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 10),
                ],
                if (status != null) ...[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: InlineNotice(message: status),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (stale) ...[
                  const InlineNotice(
                    message:
                        'Đang hiển thị dữ liệu cũ. Kiểm tra mốc cập nhật ở phần Nguồn dữ liệu.',
                  ),
                  const SizedBox(height: 14),
                ],
                if (area == null)
                  const SizedBox.shrink()
                else ...[
                  if (current != null)
                    FluidWeatherHero(
                      current: current,
                      today: today(),
                      areaName: area.name,
                      rain: model.currentForecastHour,
                      onSelect: onSelect,
                      onLocate: location == null
                          ? null
                          : () => location.useCurrent(),
                      locating: location?.busy == true,
                    )
                  else
                    FluidSurface(
                      child: model.busy
                          ? const SkeletonBlock(height: 320)
                          : DataState(
                              title: 'Chưa tải được thời tiết hiện tại',
                              message:
                                  model.currentError?.message ??
                                  model.error?.message ??
                                  'Nguồn chưa có dữ liệu.',
                              action: model.refresh,
                            ),
                    ),
                  if (current != null && model.currentError != null) ...[
                    const SizedBox(height: 12),
                    InlineNotice(
                      message:
                          'Đang hiển thị dữ liệu lần trước. ${model.currentError!.message}',
                      action: model.busy ? null : model.refresh,
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (forecast != null) ...[
                    FluidHourlyForecast(
                      key: ValueKey(forecast.areaId),
                      hours: _next24Hours(current, model.upcomingHours),
                      zone: forecast.timeZone,
                    ),
                    if (model.forecastError != null) ...[
                      const SizedBox(height: 12),
                      InlineNotice(
                        message:
                            'Chưa cập nhật được dự báo. ${model.forecastError!.message}',
                        action: model.busy ? null : model.refresh,
                      ),
                    ],
                    const SizedBox(height: 20),
                    AppResponsiveColumns(
                      breakpoint: 830,
                      mainFlex: 5,
                      asideFlex: 4,
                      main: _DailyForecast(forecast: forecast),
                      aside: _WeatherDataSource(
                        current: current,
                        forecast: forecast,
                        status: stale
                            ? 'Dữ liệu cũ'
                            : model.currentError != null ||
                                  model.forecastError != null
                            ? 'Chưa cập nhật được'
                            : model.busy
                            ? 'Đang cập nhật'
                            : null,
                      ),
                    ),
                  ] else if (!model.busy)
                    FluidSurface(
                      child: DataState(
                        title: 'Chưa tải được dự báo',
                        message:
                            model.forecastError?.message ??
                            'Nguồn chưa có dữ liệu dự báo.',
                        action: model.refresh,
                      ),
                    ),
                  if (forecast == null && current != null && !model.busy) ...[
                    const SizedBox(height: 20),
                    _WeatherDataSource(
                      current: current,
                      status: stale ? 'Dữ liệu cũ' : 'Chưa có dự báo',
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  List<HourlyWeather> _next24Hours(
    CurrentWeather? current,
    List<HourlyWeather> hours,
  ) {
    final now = DateTime.now();
    final observed = current?.validAt;
    final start = observed != null && observed.isAfter(now) ? observed : now;
    final end = start.add(const Duration(hours: 24));
    return hours
        .where(
          (hour) => !hour.validAt.isBefore(start) && hour.validAt.isBefore(end),
        )
        .take(24)
        .toList(growable: false);
  }
}

class _WeatherDataSource extends StatelessWidget {
  const _WeatherDataSource({this.current, this.forecast, this.status});

  final CurrentWeather? current;
  final WeatherForecast? forecast;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final observation = current;
    final forecast = this.forecast;
    final zone = forecast?.timeZone ?? observation!.timeZone;
    final source = forecast?.source ?? observation!.source;
    final sourceUrl = forecast?.sourceUrl ?? '';
    final observationUrl = observation?.sourceUrl ?? '';
    return FluidSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (observation != null) ...[
            const FluidSectionTitle('Điều kiện khí quyển'),
            const SizedBox(height: 14),
            if (observation.windDirection != null)
              _SourceRow(
                label: 'Hướng gió',
                value: WeatherFormat.number(
                  observation.windDirection,
                  unit: '°',
                ),
              ),
            if (observation.intervalSeconds != null)
              _SourceRow(
                label: 'Khoảng đo',
                value: WeatherFormat.number(
                  observation.intervalSeconds! / 60,
                  unit: ' phút',
                  decimals: observation.intervalSeconds! % 60 == 0 ? 0 : 1,
                ),
              ),
            if (forecast != null &&
                forecast.daily.isNotEmpty &&
                forecast.daily.first.date ==
                    WeatherFormat.dateKey(
                      observation.validAt,
                      observation.timeZone,
                    ) &&
                forecast.daily.first.precipitation != null)
              _SourceRow(
                label: 'Giáng thủy cả ngày',
                value: WeatherFormat.number(
                  forecast.daily.first.precipitation,
                  unit: ' mm',
                  decimals: 1,
                ),
              ),
            const Divider(height: 32),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const FluidSectionTitle('Nguồn dữ liệu'),
              if (status != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.mist,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      status!,
                      style: TextStyle(
                        color: context.sky.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _SourceRow(label: 'Nhà cung cấp', value: source),
          if (observation != null && observation.source != source)
            _SourceRow(label: 'Nguồn quan trắc', value: observation.source),
          _SourceRow(
            label: 'Múi giờ',
            value: zone == 'Asia/Ho_Chi_Minh' ? 'Giờ Việt Nam (UTC+7)' : zone,
          ),
          if (observation != null) ...[
            _SourceRow(
              label: 'Số liệu thời tiết',
              value: WeatherFormat.timestamp(
                observation.validAt,
                observation.timeZone,
              ),
            ),
            _SourceRow(
              label: 'Cập nhật thời tiết',
              value: WeatherFormat.timestamp(
                observation.fetchedAt,
                observation.timeZone,
              ),
            ),
          ],
          if (forecast != null)
            _SourceRow(
              label: 'Cập nhật dự báo',
              value: WeatherFormat.timestamp(forecast.fetchedAt, zone),
            ),
          ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                key: const PageStorageKey('fluid-weather-sources'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 2),
                shape: const Border(),
                collapsedShape: const Border(),
                iconColor: context.sky.primary,
                collapsedIconColor: context.sky.primary,
                expansionAnimationStyle: FluidLayout.reducedMotion(context)
                    ? AnimationStyle.noAnimation
                    : null,
                leading: Icon(
                  Icons.link_rounded,
                  size: 20,
                  color: context.sky.primary,
                ),
                title: Text(
                  'Chi tiết nguồn dữ liệu',
                  style: TextStyle(color: context.sky.primary, fontSize: 13),
                ),
                children: [
                  const Text(
                    'Cảnh nền không phải camera trực tiếp. Tư liệu bầu trời từ Pexels, Unsplash và bộ ảnh FloodAI.',
                    style: TextStyle(fontSize: 13),
                  ),
                  if (sourceUrl.isNotEmpty)
                    _SourceAddress(label: 'Dự báo', address: sourceUrl),
                  if (observationUrl.isNotEmpty && observationUrl != sourceUrl)
                    _SourceAddress(
                      label: 'Thời tiết hiện tại',
                      address: observationUrl,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final label = Text(
          this.label,
          style: TextStyle(color: context.sky.onSurfaceVariant, fontSize: 13),
        );
        final value = Text(
          this.value,
          style: TextStyle(
            color: context.sky.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        );
        if (constraints.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(16) > 20) {
          return Wrap(spacing: 8, runSpacing: 2, children: [label, value]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: label),
            const SizedBox(width: 8),
            Flexible(child: value),
          ],
        );
      },
    ),
  );
}

class _SourceAddress extends StatelessWidget {
  const _SourceAddress({required this.label, required this.address});

  final String label;
  final String address;

  Future<void> _copy(BuildContext context) async {
    var message = 'Đã sao chép địa chỉ nguồn.';
    try {
      await Clipboard.setData(ClipboardData(text: address));
    } on PlatformException {
      message = 'Không sao chép được. Hãy kiểm tra quyền của trình duyệt.';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: context.sky.onSurfaceVariant,
                ),
              ),
              Text(
                address,
                style: TextStyle(color: context.sky.primary, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FluidIconAction(
          label: 'Sao chép địa chỉ ${label.toLowerCase()}',
          icon: Icons.content_copy_rounded,
          onPressed: () => _copy(context),
        ),
      ],
    ),
  );
}

class _DailyForecast extends StatelessWidget {
  const _DailyForecast({required this.forecast});

  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final days = forecast.daily.take(7).toList(growable: false);
    final temperatures = days
        .expand((day) => [day.min, day.max])
        .whereType<double>()
        .where((value) => value.isFinite)
        .toList();
    final low = temperatures.isEmpty ? 0.0 : temperatures.reduce(math.min);
    final high = temperatures.isEmpty ? 0.0 : temperatures.reduce(math.max);
    final span = math.max(1.0, high - low);
    final now = DateTime.now();
    return FluidSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const FluidSectionTitle('Dự báo 7 ngày'),
              if (temperatures.isNotEmpty)
                Text(
                  '${WeatherFormat.temperature(low)} – ${WeatherFormat.temperature(high)}',
                  style: TextStyle(
                    color: context.sky.onSurfaceVariant,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (days.isEmpty) const Text('Chưa có dữ liệu dự báo ngày.'),
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final day = days[i];
                  final date = DateTime.tryParse(day.date);
                  final start = day.min;
                  final end = day.max;
                  final bounds =
                      start != null &&
                      end != null &&
                      start.isFinite &&
                      end.isFinite &&
                      end >= start;
                  final showRange =
                      constraints.maxWidth >= 365 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 22;
                  return Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Wrap(
                          spacing: 7,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              date == null
                                  ? day.date
                                  : WeatherFormat.day(
                                      day.date,
                                      now,
                                      forecast.timeZone,
                                    ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (date != null)
                              Text(
                                '${date.day.toString().padLeft(2, "0")}/'
                                '${date.month.toString().padLeft(2, "0")}',
                                style: TextStyle(
                                  color: context.sky.onSurfaceVariant,
                                  fontSize: 12,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Wrap(
                          spacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Tooltip(
                              message: WeatherCondition.label(day.code),
                              child: FluidWeatherIcon(
                                code: day.code,
                                isDay: true,
                                color: context.sky.primary,
                                size: 20,
                              ),
                            ),
                            Text(
                              day.probability == null
                                  ? '—'
                                  : WeatherFormat.number(
                                      day.probability,
                                      unit: '%',
                                    ),
                              style: TextStyle(
                                color: context.sky.primary,
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _DailyTemperature(value: start),
                      if (showRange)
                        Expanded(
                          flex: 6,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: LayoutBuilder(
                              builder: (context, track) => ExcludeSemantics(
                                child: Container(
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: context.line,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Stack(
                                    children: [
                                      if (bounds)
                                        Positioned(
                                          left:
                                              track.maxWidth *
                                              ((start - low) / span).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                          width:
                                              track.maxWidth *
                                              ((end - start) / span).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                          top: 0,
                                          bottom: 0,
                                          child: const DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(6),
                                              ),
                                              gradient: LinearGradient(
                                                colors: [
                                                  Color(0xff87daf7),
                                                  Color(0xffffcf86),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 8),
                      _DailyTemperature(value: end, maximum: true),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyTemperature extends StatelessWidget {
  const _DailyTemperature({required this.value, this.maximum = false});

  final double? value;
  final bool maximum;

  @override
  Widget build(BuildContext context) {
    final label = WeatherFormat.temperature(value);
    return Text(
      label,
      semanticsLabel: maximum ? 'Cao $label' : 'Thấp $label',
      style: TextStyle(
        color: maximum ? context.sky.onSurface : context.sky.onSurfaceVariant,
        fontSize: 14,
        fontWeight: maximum ? FontWeight.w700 : FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
