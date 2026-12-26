import 'package:flutter/foundation.dart';
import '../../../core/location/device_location.dart';
import '../../../core/network/api_exception.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../repositories/weather_selection_store.dart';
import 'weather_view_model.dart';

class WeatherLocationViewModel extends ChangeNotifier {
  WeatherLocationViewModel(this.weather, this.areas, this.device, this.store);
  final WeatherViewModel weather;
  final AreasRepository areas;
  final DeviceLocationSource device;
  final WeatherSelectionStore store;
  bool automatic = false, busy = false, restoring = false, _disposed = false;
  String? message, source;
  LocationIssue? issue;
  int _version = 0;
  DateTime? _lastAttempt;
  Future<void> _writes = Future.value();
  bool _valid(int version) => !_disposed && version == _version;

  Future<void> _save(WeatherSelection value, int version) async {
    // Serialize persistence so a slow old write cannot replace a new selection.
    final write = _writes.then((_) => store.write(value));
    _writes = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      if (_valid(version)) {
        message =
            'Chưa lưu được lựa chọn trên thiết bị. Bạn có thể chọn lại khi mở app.';
        notifyListeners();
      }
    }
  }

  Future<void> restore() async {
    final version = ++_version;
    restoring = true;
    notifyListeners();
    try {
      final choice = await store.read();
      if (!_valid(version) || choice == null) return;
      if (choice.automatic) {
        restoring = false;
        await useCurrent(requestPermission: false, persist: false);
      } else {
        final values = await areas.list(
          search: choice.areaCode,
          weatherOnly: true,
        );
        if (!_valid(version)) return;
        final matches = values.where((a) => a.code == choice.areaCode).toList();
        if (matches.length == 1) {
          await weather.select(matches.single);
        } else {
          message = 'Địa phương đã lưu không còn khả dụng. Vui lòng chọn lại.';
        }
      }
    } catch (_) {
      if (_valid(version)) {
        message =
            'Chưa khôi phục được lựa chọn. Bạn có thể dùng vị trí hoặc chọn địa phương thủ công.';
      }
    } finally {
      if (!_disposed && (version == _version || !restoring)) {
        restoring = false;
        notifyListeners();
      }
    }
  }

  Future<void> selectManual(Area area) async {
    final version = _beginManualSelection();
    await Future.wait([
      weather.select(area),
      _save(WeatherSelection.manual(area.code), version),
    ]);
  }

  Future<void> selectTemporary(Area area) {
    _beginManualSelection();
    return weather.select(area);
  }

  int _beginManualSelection() {
    final version = ++_version;
    automatic = false;
    busy = false;
    restoring = false;
    message = null;
    issue = null;
    source = null;
    notifyListeners();
    return version;
  }

  Future<void> useCurrent({
    bool requestPermission = true,
    bool persist = true,
  }) async {
    final version = ++_version;
    automatic = true;
    busy = true;
    restoring = false;
    message = null;
    issue = null;
    source = null;
    _lastAttempt = DateTime.now();
    weather.clearSelection();
    notifyListeners();
    try {
      if (persist) await _save(const WeatherSelection.device(), version);
      if (!_valid(version)) return;
      final position = await device.current(
        requestPermission: requestPermission,
      );
      if (!_valid(version)) return;
      final result = await areas.resolveLocation(position);
      if (!_valid(version)) return;
      if (result.status != 'MATCHED' || result.area == null) {
        message = switch (result.status) {
          'AMBIGUOUS' =>
            'Vị trí gần ranh giới hoặc chưa đủ chính xác để chọn tỉnh/thành. Vui lòng chọn thủ công.',
          'OUTSIDE_COVERAGE' =>
            'Vị trí nằm ngoài vùng dữ liệu địa giới đang hỗ trợ. Vui lòng chọn thủ công.',
          'AREA_UNAVAILABLE' =>
            'Địa phương tại vị trí này chưa có dữ liệu thời tiết. Vui lòng chọn thủ công.',
          _ => 'Chưa xác định được địa phương. Vui lòng chọn thủ công.',
        };
        return;
      }
      source = result.source;
      busy = false;
      notifyListeners();
      await weather.select(result.area!);
    } on LocationFailure catch (e) {
      if (_valid(version)) {
        message = e.message;
        issue = e.issue;
      }
    } on ApiException catch (e) {
      if (_valid(version)) {
        message = 'Chưa xác định được khu vực từ server. ${e.message}';
      }
    } catch (_) {
      if (_valid(version)) {
        message =
            'Phản hồi xác định khu vực chưa hợp lệ. Bạn có thể chọn địa phương thủ công.';
      }
    } finally {
      if (_valid(version)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> resumed() async {
    if (!automatic ||
        busy ||
        restoring ||
        (_lastAttempt != null &&
            DateTime.now().difference(_lastAttempt!) <
                const Duration(minutes: 1))) {
      return;
    }
    await useCurrent(requestPermission: false, persist: false);
  }

  Future<void> openSettings() async {
    try {
      if (issue == LocationIssue.disabled) {
        await device.openLocationSettings();
      } else {
        await device.openPermissionSettings();
      }
    } catch (_) {
      if (!_disposed) {
        message =
            'Không mở được cài đặt. Hãy vào Cài đặt điện thoại để cấp quyền vị trí cho FloodAI.';
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_version;
    super.dispose();
  }
}
