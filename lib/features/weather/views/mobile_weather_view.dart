import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/location/device_location.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../models/weather.dart';
import '../presentation/mobile_weather_atmosphere.dart';
import '../presentation/weather_condition.dart';
import '../presentation/weather_format.dart';
import '../presentation/weather_media.dart';
import '../presentation/weather_period.dart';
import '../view_models/weather_location_view_model.dart';
import '../view_models/weather_view_model.dart';
import 'widgets/fluid_hourly_forecast.dart';
import 'widgets/fluid_weather_icon.dart';
import 'widgets/weather_background.dart';
import 'widgets/weather_source.dart';

class MobileWeatherView extends StatefulWidget {
  const MobileWeatherView({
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
  State<MobileWeatherView> createState() => _MobileWeatherViewState();
}

class _MobileWeatherViewState extends State<MobileWeatherView> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.model, widget.location]),
    builder: (context, _) {
      final model = widget.model;
      final current = model.current;
      final forecast = model.forecast;
      final period = weatherPeriod(
        validAt: current?.validAt,
        timeZone: current?.timeZone,
        isDay: current?.isDay,
      );
      final scene = weatherScene(
        current?.code,
        current?.isDay,
        validAt: current?.validAt,
        timeZone: current?.timeZone,
      );
      final sky = mobileWeatherScene(scene, current?.code);
      final canMove =
          current != null &&
          !MobileMotion.reduced(context) &&
          (WeatherMedia.forMobileSky(sky, period).video != null ||
              MobileWeatherAtmosphere.supports(sky));
      final stale =
          current?.isStale == true ||
          forecast?.isStale == true ||
          (current != null && model.currentError != null) ||
          (forecast != null && model.forecastError != null);
      final place = model.area?.name;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFF142536),
          body: WeatherBackground(
            mobileSky: true,
            scene: sky,
            period: period,
            currentWeather: current,
            animate: canMove && !_paused,
            child: SafeArea(
              bottom: false,
              child: AppContentWidth(
                child: RefreshIndicator(
                  onRefresh: model.refresh,
                  child: ListView(
                    key: const PageStorageKey('weather-scroll'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      18,
                    ).withBottomInsetOf(context),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: OutlinedButton.icon(
                                key: const ValueKey('mobile-weather-area'),
                                onPressed: widget.onSelect,
                                style: _glassButton,
                                icon: const Icon(
                                  Icons.place_outlined,
                                  size: 20,
                                ),
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        place ?? 'Chọn khu vực xem thời tiết',
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.expand_more_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (canMove)
                            IconButton(
                              tooltip: _paused
                                  ? 'Phát nền thời tiết'
                                  : 'Tạm dừng nền thời tiết',
                              style: _glassButton,
                              icon: Icon(
                                _paused
                                    ? Icons.play_arrow_rounded
                                    : Icons.pause_rounded,
                              ),
                              onPressed: () =>
                                  setState(() => _paused = !_paused),
                            ),
                          if (widget.location case final location?)
                            IconButton(
                              key: const ValueKey('use-device-location'),
                              tooltip: 'Dùng vị trí hiện tại',
                              style: _glassButton,
                              icon: const Icon(
                                Icons.my_location_rounded,
                                size: 21,
                              ),
                              onPressed: location.busy
                                  ? null
                                  : () => location.useCurrent(),
                            ),
                        ],
                      ),
                      if (model.busy || widget.location?.busy == true)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      if (widget.location case final location?
                          when location.message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: _AtmospherePanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(location.message!, style: _metadata),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    TextButton(
                                      style: _locationAction,
                                      onPressed: widget.onSelect,
                                      child: const Text('Chọn thủ công'),
                                    ),
                                    if (location.issue ==
                                            LocationIssue.disabled ||
                                        location.issue ==
                                            LocationIssue.deniedForever)
                                      TextButton(
                                        style: _locationAction,
                                        onPressed: location.openSettings,
                                        child: const Text('Mở cài đặt'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      if (current != null) ...[
                        _Current(weather: current, daily: widget.today()),
                        const SizedBox(height: 15),
                        _AtmospherePanel(
                          child: _WeatherMetrics(
                            current: current,
                            rain: model.currentForecastHour,
                          ),
                        ),
                      ] else if (model.busy ||
                          widget.location?.restoring == true)
                        const _AtmospherePanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBlock(
                                width: 110,
                                height: 60,
                                onPhoto: true,
                              ),
                              SizedBox(height: 12),
                              SkeletonBlock(height: 104, onPhoto: true),
                            ],
                          ),
                        )
                      else if (place != null)
                        _AtmospherePanel(
                          child: DataState(
                            title: 'Chưa tải được thời tiết',
                            message: 'Kiểm tra kết nối rồi thử lại.',
                            onPhoto: true,
                            action: model.refresh,
                          ),
                        )
                      else if (widget.location?.message == null)
                        const _AtmospherePanel(
                          child: DataState(
                            title: 'Chưa chọn khu vực',
                            message:
                                'Chọn một khu vực hoặc dùng vị trí hiện tại để xem dự báo.',
                            icon: Icons.place_outlined,
                            onPhoto: true,
                          ),
                        ),
                      if (stale) ...[
                        const SizedBox(height: 12),
                        _AtmospherePanel(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                color: Color(0xFFFFDD9B),
                                size: 20,
                              ),
                              Text(
                                'Dữ liệu cũ · ${_updated(current, forecast)}',
                                style: _metadata.copyWith(
                                  color: const Color(0xFFFFDD9B),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: model.busy ? null : model.refresh,
                                child: const Text('Tải lại'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (forecast != null) ...[
                        const SizedBox(height: 14),
                        _AtmospherePanel(
                          child: FluidHourlyForecast(
                            key: ValueKey(forecast.areaId),
                            hours: model.upcomingHours
                                .take(24)
                                .toList(growable: false),
                            zone: forecast.timeZone,
                            onPhoto: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _AtmospherePanel(child: _Daily(forecast: forecast)),
                      ] else if (model.forecastError != null &&
                          !model.busy) ...[
                        const SizedBox(height: 14),
                        _AtmospherePanel(
                          child: DataState(
                            title: 'Chưa tải được dự báo',
                            message: 'Kiểm tra kết nối rồi tải lại.',
                            onPhoto: true,
                            action: model.refresh,
                          ),
                        ),
                      ],
                      if (current != null || forecast != null) ...[
                        const SizedBox(height: 14),
                        _AtmospherePanel(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: ExpansionTile(
                            key: const PageStorageKey('mobile-weather-source'),
                            tilePadding: EdgeInsets.zero,
                            iconColor: Colors.white,
                            collapsedIconColor: Colors.white,
                            textColor: Colors.white,
                            collapsedTextColor: Colors.white,
                            shape: const Border(),
                            collapsedShape: const Border(),
                            expansionAnimationStyle:
                                MobileMotion.reduced(context)
                                ? AnimationStyle.noAnimation
                                : null,
                            leading: const Icon(
                              Icons.info_outline_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                            title: const Text(
                              'Nguồn dữ liệu thời tiết',
                              style: _metadata,
                            ),
                            subtitle: Text(
                              '${current?.source ?? forecast!.source} · ${_updated(current, forecast)}',
                              style: _metadata,
                            ),
                            children: [
                              WeatherSource(
                                compact: true,
                                current: current,
                                forecast: forecast,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  String _updated(CurrentWeather? current, WeatherForecast? forecast) {
    if (current != null) {
      return 'Cập nhật ${WeatherFormat.clock(current.fetchedAt, current.timeZone)}';
    }
    if (forecast != null) {
      return 'Cập nhật ${WeatherFormat.clock(forecast.fetchedAt, forecast.timeZone)}';
    }
    return 'Chưa có thời gian cập nhật';
  }
}

const _metadata = TextStyle(
  color: Color(0xFFE6F0F6),
  fontSize: 12,
  height: 1.4,
  fontFeatures: [FontFeature.tabularFigures()],
);

final _locationAction = TextButton.styleFrom(
  foregroundColor: Colors.white,
  minimumSize: const Size(48, 48),
);

const _glassButton = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(48, 48)),
  backgroundColor: WidgetStatePropertyAll(Color(0x3E2B4555)),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  overlayColor: WidgetStatePropertyAll(Color(0x27FFFFFF)),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0x2FFFFFFF))),
  shape: WidgetStatePropertyAll(StadiumBorder()),
);

class _AtmospherePanel extends StatelessWidget {
  const _AtmospherePanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0x99415460),
      border: Border.all(color: const Color(0x26ECF9FF)),
      borderRadius: BorderRadius.circular(19),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class _Current extends StatelessWidget {
  const _Current({required this.weather, required this.daily});
  final CurrentWeather weather;
  final DailyWeather? daily;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final compact =
          limits.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(16) > 22;
      final temperature = Text(
        WeatherFormat.temperature(weather.temperature),
        key: const ValueKey('current-temperature'),
        semanticsLabel: weather.temperature == null
            ? 'Chưa có nhiệt độ'
            : 'Nhiệt độ ${weather.temperature!.round()} độ C',
        style: const TextStyle(
          fontSize: 76,
          letterSpacing: -5,
          height: 1,
          color: Colors.white,
          fontWeight: FontWeight.w500,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      );
      final condition = Column(
        crossAxisAlignment: compact
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            WeatherCondition.label(weather.code),
            textAlign: compact ? TextAlign.start : TextAlign.end,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (daily != null)
            Text(
              'Cao ${WeatherFormat.temperature(daily!.max)} · Thấp ${WeatherFormat.temperature(daily!.min)}',
              style: _metadata,
            ),
          Text(
            WeatherFormat.timestamp(weather.validAt, weather.timeZone),
            style: _metadata,
          ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compact) ...[
            temperature,
            condition,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                temperature,
                const SizedBox(width: 10),
                Expanded(child: condition),
              ],
            ),
          const SizedBox(height: 6),
          Text(
            'Cảm giác như ${WeatherFormat.temperature(weather.apparentTemperature)}',
            style: _metadata,
          ),
        ],
      );
    },
  );
}

class _WeatherMetrics extends StatelessWidget {
  const _WeatherMetrics({required this.current, required this.rain});
  final CurrentWeather current;
  final HourlyWeather? rain;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        Icons.grain_rounded,
        'Khả năng mưa',
        WeatherFormat.number(rain?.probability, unit: '%'),
      ),
      (
        Icons.water_drop_outlined,
        'Độ ẩm',
        WeatherFormat.number(current.humidity, unit: '%'),
      ),
      (
        Icons.air_rounded,
        'Gió',
        WeatherFormat.number(current.windSpeed, unit: ' km/h', decimals: 1),
      ),
      (
        Icons.umbrella_outlined,
        current.intervalSeconds == 900 ? 'Mưa trong 15 phút' : 'Lượng mưa',
        WeatherFormat.number(current.precipitation, unit: ' mm', decimals: 1),
      ),
    ];
    return LayoutBuilder(
      builder: (context, limits) {
        const gap = 12.0;
        final columns =
            limits.maxWidth > 263 &&
                MediaQuery.textScalerOf(context).scale(14) <= 21
            ? 2
            : 1;
        final width = (limits.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 11,
          children: [
            for (final (icon, label, value) in metrics)
              SizedBox(
                width: width,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: const Color(0x33EFF8FF),
                      foregroundColor: Colors.white,
                      child: Icon(icon, size: 17),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: _metadata),
                          Text(
                            value,
                            style: _metadata.copyWith(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Daily extends StatelessWidget {
  const _Daily({required this.forecast});
  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final days = forecast.daily.take(7).toList();
    final values = days
        .expand((day) => [day.min, day.max])
        .whereType<double>()
        .toList();
    final low = values.isEmpty ? 0.0 : values.reduce(math.min);
    final high = values.isEmpty ? 1.0 : values.reduce(math.max);
    final span = math.max(1.0, high - low);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dự báo 7 ngày',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (days.isEmpty)
          const Text('Chưa có dữ liệu dự báo ngày.', style: _metadata),
        for (final day in days)
          LayoutBuilder(
            builder: (context, limits) {
              final compact =
                  limits.maxWidth < 290 ||
                  MediaQuery.textScalerOf(context).scale(14) > 19;
              final label = Text(
                WeatherFormat.day(day.date, DateTime.now(), forecast.timeZone),
                style: _metadata.copyWith(fontWeight: FontWeight.w600),
              );
              final rain = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FluidWeatherIcon(
                    code: day.code,
                    size: 17,
                    color: const Color(0xFFC1E7FF),
                    isDay: true,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    day.probability == null
                        ? '—'
                        : WeatherFormat.number(day.probability, unit: '%'),
                    style: _metadata,
                  ),
                ],
              );
              final range = Semantics(
                label:
                    'Thấp ${WeatherFormat.temperature(day.min)}, cao ${WeatherFormat.temperature(day.max)}',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Text(
                        WeatherFormat.temperature(day.min),
                        style: _metadata,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, bar) => Stack(
                            children: [
                              Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              if (day.min != null && day.max != null)
                                PositionedDirectional(
                                  start:
                                      bar.maxWidth *
                                      ((day.min! - low) / span).clamp(0, 1),
                                  width:
                                      bar.maxWidth *
                                      ((day.max! - day.min!) / span).clamp(
                                        0,
                                        1,
                                      ),
                                  top: 0,
                                  bottom: 0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF6DBBDB),
                                          Color(0xFFF2C68D),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        WeatherFormat.temperature(day.max),
                        style: _metadata.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: compact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(spacing: 10, children: [label, rain]),
                          const SizedBox(height: 5),
                          range,
                        ],
                      )
                    : Row(
                        children: [
                          SizedBox(width: 75, child: label),
                          SizedBox(width: 69, child: rain),
                          const SizedBox(width: 3),
                          Expanded(child: range),
                        ],
                      ),
              );
            },
          ),
      ],
    );
  }
}
