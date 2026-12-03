import '../view_models/weather_location_view_model.dart';
import 'widgets/weather_location_controls.dart';
import '../../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/weather.dart';
import '../presentation/weather_format.dart';
import '../presentation/weather_period.dart';
import '../view_models/weather_view_model.dart';
import 'widgets/current_weather_section.dart';
import 'widgets/daily_forecast_section.dart';
import 'widgets/hourly_forecast_section.dart';
import 'widgets/location_selector.dart';
import 'widgets/weather_background.dart';
import 'widgets/weather_loading.dart';
import 'widgets/weather_source.dart';
import 'package:flutter/foundation.dart';
import 'fluid_weather_view.dart';
import 'mobile_weather_view.dart';

class WeatherView extends StatelessWidget {
  const WeatherView({
    super.key,
    required this.model,
    required this.areas,
    this.location,
    this.onRivers,
  });
  final WeatherViewModel model;
  final AreasRepository areas;
  final WeatherLocationViewModel? location;
  final VoidCallback? onRivers;

  Future<void> select(BuildContext context) async {
    final area = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(
          repository: areas,
          picker: true,
          weatherOnly: true,
          selectedArea: model.area,
        ),
      ),
    );
    if (area != null && context.mounted) {
      if (location != null) {
        await location!.selectManual(area);
      } else {
        await model.select(area);
      }
    }
  }

  DailyWeather? get today {
    final value = model.current;
    if (value == null) return null;
    for (final day in model.forecast?.daily ?? <DailyWeather>[]) {
      if (day.date == WeatherFormat.dateKey(value.validAt, value.timeZone)) {
        return day;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => kIsWeb
      ? FluidWeatherView(
          model: model,
          location: location,
          onSelect: () => select(context),
          today: () => today,
        )
      : isFloodMobile
      ? MobileWeatherView(
          model: model,
          location: location,
          onSelect: () => select(context),
          today: () => today,
        )
      : AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: ListenableBuilder(
            listenable: model,
            builder: (context, _) => Scaffold(
              backgroundColor: AppColors.weatherBackdrop,
              body: SafeArea(
                bottom: false,
                child: ColoredBox(
                  color: AppColors.background,
                  child: RefreshIndicator(
                    onRefresh: model.refresh,
                    child: CustomScrollView(
                      key: const PageStorageKey('weather-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: AppContentWidth(
                            webMaxWidth: 1152,
                            child: WeatherBackground(
                              key: ValueKey(model.area?.id),
                              animate: true,
                              period: weatherPeriod(
                                validAt: model.current?.validAt,
                                timeZone: model.current?.timeZone,
                                isDay: model.current?.isDay,
                              ),
                              scene: weatherScene(
                                model.current?.code,
                                model.current?.isDay,
                                validAt: model.current?.validAt,
                                timeZone: model.current?.timeZone,
                              ),
                              child: SafeArea(
                                bottom: false,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    16,
                                    16,
                                    24,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'FloodAI',
                                        style: AppTypography.label.copyWith(
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      LocationSelector(
                                        name: model.area?.name,
                                        onTap: () => select(context),
                                      ),
                                      const SizedBox(height: 16),
                                      if (location != null &&
                                          model.area != null)
                                        WeatherLocationControls(
                                          model: location!,
                                          onManual: () => select(context),
                                        ),
                                      if (model.current?.isStale == true ||
                                          model.forecast?.isStale == true)
                                        const DataState(
                                          title: 'Đang hiển thị dữ liệu cũ',
                                          message:
                                              'Nguồn thời tiết chưa cập nhật. Xem thời gian lấy dữ liệu trong phần nguồn.',
                                          onPhoto: true,
                                        ),
                                      if (model.area == null)
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            DataState(
                                              title:
                                                  'Thời tiết nơi bạn quan tâm',
                                              message:
                                                  'Chọn một khu vực để xem thời tiết hiện tại và dự báo từ nguồn dữ liệu thật.',
                                              icon: AppIcons.locationOnOutlined,
                                              onPhoto: true,
                                              action: () => select(context),
                                              actionLabel:
                                                  'Chọn khu vực xem thời tiết',
                                            ),
                                            if (location != null)
                                              WeatherLocationControls(
                                                model: location!,
                                                onManual: () => select(context),
                                              ),
                                          ],
                                        )
                                      else if (model.busy &&
                                          model.current == null &&
                                          model.forecast == null)
                                        const WeatherLoading()
                                      else ...[
                                        if (model.busy)
                                          Padding(
                                            padding: EdgeInsets.only(
                                              bottom: 16,
                                            ),
                                            child: Semantics(
                                              liveRegion: true,
                                              label: 'Đang cập nhật thời tiết',
                                              child: LinearProgressIndicator(
                                                minHeight: 2,
                                              ),
                                            ),
                                          ),
                                        if (model.current != null) ...[
                                          CurrentWeatherSection(
                                            current: model.current!,
                                            today: today,
                                            rainHour: model.currentForecastHour,
                                          ),
                                          if (model.currentError != null) ...[
                                            const SizedBox(height: 12),
                                            InlineNotice(
                                              onPhoto: true,
                                              message:
                                                  'Đang hiển thị dữ liệu lần tải trước của ${model.area!.name}. ${model.currentError!.message}',
                                              action: model.busy
                                                  ? null
                                                  : model.refresh,
                                            ),
                                          ],
                                        ] else
                                          DataState(
                                            title:
                                                'Chưa tải được thời tiết hiện tại',
                                            message:
                                                model.currentError?.message ??
                                                model.error?.message ??
                                                'Nguồn chưa cung cấp dữ liệu.',
                                            onPhoto: true,
                                            action: model.busy
                                                ? null
                                                : model.refresh,
                                          ),
                                        const SizedBox(height: 24),
                                        if (model.forecast != null)
                                          HourlyForecastSection(
                                            hours: model.upcomingHours,
                                            timeZone: model.forecast!.timeZone,
                                          )
                                        else
                                          DataState(
                                            title: 'Chưa tải được dự báo',
                                            message:
                                                model.forecastError?.message ??
                                                'Nguồn chưa cung cấp dữ liệu dự báo.',
                                            onPhoto: true,
                                            action: model.busy
                                                ? null
                                                : model.refresh,
                                          ),
                                        if (model.forecastError != null &&
                                            model.forecast != null) ...[
                                          const SizedBox(height: 12),
                                          InlineNotice(
                                            onPhoto: true,
                                            message:
                                                'Dự báo đang hiển thị từ lần tải trước. ${model.forecastError!.message}',
                                            action: model.busy
                                                ? null
                                                : model.refresh,
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (model.area != null)
                          SliverToBoxAdapter(
                            child: AppContentWidth(
                              webMaxWidth: 1152,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
                                  16,
                                  32,
                                ),
                                child: AppResponsiveColumns(
                                  main: model.busy && model.forecast == null
                                      ? const WeatherLoading(onPhoto: false)
                                      : model.forecast != null
                                      ? DailyForecastSection(
                                          days: model.forecast!.daily,
                                          timeZone: model.forecast!.timeZone,
                                        )
                                      : DataState(
                                          title: 'Dự báo 7 ngày chưa khả dụng',
                                          message:
                                              model.forecastError?.message ??
                                              'Chưa có dữ liệu.',
                                          action: model.busy
                                              ? null
                                              : model.refresh,
                                        ),
                                  aside: WeatherSource(
                                    current: model.current,
                                    forecast: model.forecast,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SliverBottomInset(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
}
