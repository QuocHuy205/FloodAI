import 'package:flutter/foundation.dart';
import '../../../core/network/api_exception.dart';
import '../../community/models/community.dart';
import '../../community/repositories/community_repository.dart';
import '../../weather/models/weather.dart';
import '../../weather/repositories/weather_repository.dart';
import '../models/area.dart';

class OverviewSection<T> {
  T? data;
  ApiException? error;
  bool loading = false;
  int revision = 0;
}

class AreaOverviewViewModel extends ChangeNotifier {
  AreaOverviewViewModel(this.area, this._weather, this._community);
  final Area area;
  final WeatherRepository _weather;
  final CommunityRepository _community;
  final weather = OverviewSection<CurrentWeather>();
  final posts = OverviewSection<List<CommunityPost>>();
  bool _disposed = false;

  Future<void> refresh() => Future.wait([loadWeather(), loadPosts()]);
  Future<void> loadWeather() => _load(weather, () async {
    final result = await _weather.current(area.id);
    if (result.areaId != area.id) {
      throw const ApiException(
        ApiErrorKind.invalidResponse,
        'Phản hồi thời tiết không khớp khu vực.',
      );
    }
    return result;
  });
  Future<void> loadPosts() => _load(posts, () async {
    final result = await _community.feed(area.id, pageSize: 2);
    if (result.items.any((post) => post.status != 'APPROVED')) {
      throw const ApiException(
        ApiErrorKind.invalidResponse,
        'Chưa thể xác nhận nội dung công khai. Vui lòng thử lại.',
      );
    }
    // The backend includes descendants of the selected administrative area.
    return result.items.take(2).toList(growable: false);
  });
  Future<void> _load<T>(
    OverviewSection<T> section,
    Future<T> Function() fetch,
  ) async {
    if (_disposed) return;
    final revision = ++section.revision;
    section.loading = true;
    section.error = null;
    notifyListeners();
    try {
      final data = await fetch();
      if (!_disposed && revision == section.revision) section.data = data;
    } catch (e) {
      if (!_disposed && revision == section.revision) {
        section.error = e is ApiException
            ? e
            : const ApiException(
                ApiErrorKind.invalidResponse,
                'Dữ liệu chưa tương thích. Vui lòng thử lại.',
              );
      }
    } finally {
      if (!_disposed && revision == section.revision) {
        section.loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
