import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum LocationIssue {
  denied,
  deniedForever,
  disabled,
  timeout,
  imprecise,
  unavailable,
}

class LocationFailure implements Exception {
  const LocationFailure(this.issue, this.message);
  final LocationIssue issue;
  final String message;
}

class DevicePosition {
  const DevicePosition(this.latitude, this.longitude, this.accuracyMeters);
  final double latitude, longitude, accuracyMeters;
}

abstract interface class DeviceLocationSource {
  Future<DevicePosition> current({required bool requestPermission});
  Future<void> openPermissionSettings();
  Future<void> openLocationSettings();
}

class GeolocatorLocationSource implements DeviceLocationSource {
  @override
  Future<DevicePosition> current({required bool requestPermission}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationFailure(
          LocationIssue.disabled,
          'Dịch vụ vị trí đang tắt. Bật vị trí hoặc chọn địa phương thủ công.',
        );
      }
      // A browser asks on getCurrentPosition. Passive restore and resume must
      // check the grant without triggering a browser prompt.
      if (!kIsWeb || !requestPermission) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied && requestPermission) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.deniedForever) {
          throw const LocationFailure(
            LocationIssue.deniedForever,
            kIsWeb
                ? 'Hãy cho phép vị trí trong cài đặt trang của trình duyệt.'
                : 'Quyền vị trí đã bị từ chối. Bạn có thể cấp lại trong cài đặt ứng dụng.',
          );
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw const LocationFailure(
            LocationIssue.denied,
            'Chưa có quyền vị trí. Bạn vẫn có thể chọn địa phương thủ công.',
          );
        }
      }
      final point = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!point.latitude.isFinite ||
          !point.longitude.isFinite ||
          !point.accuracy.isFinite ||
          point.accuracy < 1 ||
          point.accuracy > 10000 ||
          DateTime.now().difference(point.timestamp).abs() >
              const Duration(minutes: 2)) {
        throw const LocationFailure(
          LocationIssue.imprecise,
          'Vị trí chưa đủ chính xác hoặc đã cũ. Hãy thử lại hoặc chọn thủ công.',
        );
      }
      return DevicePosition(point.latitude, point.longitude, point.accuracy);
    } on LocationFailure {
      rethrow;
    } on PermissionDeniedException {
      throw const LocationFailure(
        LocationIssue.denied,
        kIsWeb
            ? 'Trình duyệt chưa cấp quyền vị trí. Hãy kiểm tra quyền của trang hoặc chọn địa phương thủ công.'
            : 'Chưa có quyền vị trí. Bạn vẫn có thể chọn địa phương thủ công.',
      );
    } on TimeoutException {
      throw const LocationFailure(
        LocationIssue.timeout,
        'Chưa lấy được vị trí trong thời gian chờ. Hãy thử lại hoặc chọn thủ công.',
      );
    } catch (_) {
      throw const LocationFailure(
        LocationIssue.unavailable,
        kIsWeb
            ? 'Không lấy được vị trí. Vị trí trên Web cần trình duyệt hỗ trợ và trang HTTPS hoặc localhost. Bạn vẫn có thể chọn thủ công.'
            : 'Không lấy được vị trí trên thiết bị này. Bạn có thể chọn địa phương thủ công.',
      );
    }
  }

  @override
  Future<void> openPermissionSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
