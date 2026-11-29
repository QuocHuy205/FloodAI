import '../../../core/network/api_exception.dart';
import '../../../core/state/view_model.dart';
import '../../areas/models/area.dart';
import '../models/weather.dart';
import '../repositories/weather_repository.dart';

typedef WeatherResult<T> = ({T? data, ApiException? error});

class WeatherViewModel extends ViewModel {
  WeatherViewModel(this._repository);
  final WeatherRepository _repository;
  Area? area;
  CurrentWeather? current;
  WeatherForecast? forecast;
  ApiException? currentError, forecastError;

  Future<WeatherResult<T>> _capture<T>(Future<T> Function() fetch) async {
    try {
      return (data: await fetch(), error: null);
    } on ApiException catch (error) {
      return (data: null, error: error);
    } catch (_) {
      return (
        data: null,
        error: const ApiException(
          ApiErrorKind.invalidResponse,
          'Dữ liệu thời tiết chưa tương thích. Vui lòng thử lại.',
        ),
      );
    }
  }

  Future<void> select(Area next) {
    if (area?.id != next.id) {
      current = null;
      forecast = null;
    }
    area = next;
    currentError = null;
    forecastError = null;
    return load(
      () async {
        // Start both requests before awaiting either; partial success remains usable.
        final currentRequest = _capture(() async {
          final value = await _repository.current(next.id);
          if (value.areaId != next.id) {
            throw const ApiException(
              ApiErrorKind.invalidResponse,
              'Phản hồi thời tiết không khớp khu vực đã chọn.',
            );
          }
          return value;
        });
        final forecastRequest = _capture(() async {
          final value = await _repository.forecast(next.id);
          if (value.areaId != next.id) {
            throw const ApiException(
              ApiErrorKind.invalidResponse,
              'Phản hồi dự báo không khớp khu vực đã chọn.',
            );
          }
          return value;
        });
        return (await currentRequest, await forecastRequest);
      },
      (result) {
        currentError = result.$1.error;
        forecastError = result.$2.error;
        current = result.$1.data ?? current;
        forecast = result.$2.data ?? forecast;
      },
    );
  }

  void clearSelection() {
    invalidate();
    area = null;
    current = null;
    forecast = null;
    currentError = null;
    forecastError = null;
    notifyListeners();
  }

  Future<void> refresh() => area == null ? Future.value() : select(area!);

  HourlyWeather? get currentForecastHour {
    final at = current?.validAt;
    if (at == null) return null;
    for (final hour in forecast?.hourly ?? <HourlyWeather>[]) {
      if (!hour.validAt.isAfter(at) &&
          at.difference(hour.validAt) < const Duration(hours: 1)) {
        return hour;
      }
    }
    return null;
  }

  List<HourlyWeather> get upcomingHours {
    final reference = current?.validAt ?? DateTime.now();
    return (forecast?.hourly
              .where((hour) => !hour.validAt.isBefore(reference))
              .toList() ??
          [])
      ..sort((a, b) => a.validAt.compareTo(b.validAt));
  }
}
