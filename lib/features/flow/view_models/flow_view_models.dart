import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../areas/models/area.dart';
import '../models/flow.dart';
import '../repositories/flow_repository.dart';

ApiException flowFailure(Object error) => error is ApiException
    ? error
    : const ApiException(
        ApiErrorKind.invalidResponse,
        'Dữ liệu dự báo chưa tương thích. Vui lòng thử lại.',
      );

String flowError(ApiException error) => switch (error.statusCode) {
  422 => 'Điểm này chưa được kích hoạt dự báo GloFAS.',
  429 => 'Đã đạt giới hạn yêu cầu. Vui lòng chờ một phút rồi thử lại.',
  503 => 'Nguồn GloFAS tạm thời không khả dụng. Vui lòng thử lại sau.',
  _ => error.message,
};

String searchFlow(String input) {
  var result = input.toLowerCase().trim();
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  for (final entry in groups.entries) {
    for (final rune in entry.value.runes) {
      result = result.replaceAll(String.fromCharCode(rune), entry.key);
    }
  }
  return result;
}

class FlowCatalogViewModel extends ChangeNotifier {
  FlowCatalogViewModel(this.repository, {this.onForecast});
  final void Function(FlowForecast)? onForecast;

  // A launch may arrive before the lazily built river tab has a listener.
  FlowLocation? _widgetPoint;
  void requestWidgetPoint(FlowLocation point) {
    if (!point.supported) return;
    _widgetPoint = point;
    notifyListeners();
  }

  FlowLocation? takeWidgetPoint() {
    final point = _widgetPoint;
    _widgetPoint = null;
    return point;
  }

  final FlowRepository repository;
  List<FlowBasin> basins = [];
  List<FlowLocation> locations = [];
  Area? area;
  String? basinCode, mappingStatus;
  String query = '';
  bool initialized = false, busy = false, _disposed = false;
  ApiException? error;
  int _version = 0;
  void search(String value) {
    query = value;
    notifyListeners();
  }

  void selectBasin(String? code) {
    basinCode = code;
    notifyListeners();
  }

  Future<void> selectArea(Area? value) {
    area = value;
    return initialize();
  }

  List<FlowBasin> get visibleBasins =>
      basins.where((b) => basinCode == null || b.code == basinCode).toList();
  List<FlowLocation> matching(FlowBasin basin) => locations.where((p) {
    final key = searchFlow('${p.name} ${p.code} ${basin.name} ${p.branchCode}');
    return p.basinCode == basin.code &&
        searchFlow(query).split(RegExp(r'\s+')).every(key.contains);
  }).toList();
  Future<void> initialize() async {
    final version = ++_version, selected = area;
    initialized = true;
    busy = true;
    error = null;
    // Clear old-area content before requests start; never mix area names and data.
    basins = [];
    locations = [];
    basinCode = null;
    mappingStatus = null;
    notifyListeners();
    try {
      final results = await Future.wait<Object?>([
        repository.basins(areaCode: selected?.code),
        repository.locations(areaCode: selected?.code),
        if (selected != null) repository.areaMapping(selected.code),
      ]);
      if (_disposed || version != _version) return;
      final nextBasins = results[0] as List<FlowBasin>;
      final nextLocations = results[1] as List<FlowLocation>;
      if (nextBasins.map((b) => b.code).toSet().length != nextBasins.length ||
          nextLocations.map((p) => p.code).toSet().length !=
              nextLocations.length ||
          nextLocations.any(
            (p) => !nextBasins.any((b) => b.code == p.basinCode),
          )) {
        throw const FormatException('Inconsistent registry');
      }
      basins = nextBasins;
      locations = nextLocations;
      mappingStatus = selected == null ? null : results[2] as String;
    } catch (e) {
      if (!_disposed && version == _version) error = flowFailure(e);
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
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

class FlowForecastViewModel extends ChangeNotifier {
  FlowForecastViewModel(this.repository, this.location);
  final FlowRepository repository;
  final FlowLocation location;
  FlowForecast? data;
  bool busy = false, _disposed = false;
  ApiException? error;
  int _version = 0;
  Future<void> refresh() async {
    final version = ++_version;
    if (data?.stale != true) data = null;
    error = null;
    if (!location.supported) {
      notifyListeners();
      return;
    }
    busy = true;
    notifyListeners();
    try {
      final result = await repository.forecast(location.code);
      if (result.basinCode != location.basinCode) {
        throw const FormatException('Basin mismatch');
      }
      if (!_disposed && version == _version) data = result;
    } catch (e) {
      if (!_disposed && version == _version) error = flowFailure(e);
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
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

class FlowFollowsViewModel extends ChangeNotifier {
  FlowFollowsViewModel(this.repository, this.session) {
    session.addListener(_sessionChanged);
    _sessionChanged();
  }
  final FlowRepository repository;
  final SessionController session;
  List<FlowFollow> items = [];
  Set<String> saving = {};
  bool busy = false, loaded = false, _disposed = false;
  ApiException? error;
  int _version = 0, _generation = -1;
  int? _userId;
  bool get signedIn => session.user != null;
  bool contains(String type, String code) =>
      items.any((i) => i.key == '$type/$code');
  void _sessionChanged() {
    if (_generation == session.generation && _userId == session.user?.id) {
      return;
    }
    _generation = session.generation;
    _userId = session.user?.id;
    ++_version;
    items = [];
    saving = {};
    busy = false;
    loaded = false;
    error = null;
    if (signedIn) {
      unawaited(refresh());
    } else {
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (!signedIn || saving.isNotEmpty) return;
    final version = ++_version;
    busy = true;
    loaded = false;
    error = null;
    notifyListeners();
    try {
      final result = await repository.follows();
      if (!_disposed && version == _version) {
        items = result;
        loaded = true;
      }
    } catch (e) {
      if (!_disposed && version == _version) error = flowFailure(e);
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> toggle(String type, String code) async {
    final key = '$type/$code';
    if (!signedIn || !loaded || busy || saving.isNotEmpty) return;
    final version = _version;
    final follow = !contains(type, code);
    saving.add(key);
    error = null;
    notifyListeners();
    try {
      await repository.setFollow(type, code, follow);
      if (_disposed || version != _version) return;
      // Re-read server state; no invented names/status and no optimistic success.
      final result = await repository.follows();
      if (!_disposed && version == _version) items = result;
    } catch (e) {
      if (!_disposed && version == _version) {
        error = flowFailure(e);
        loaded = false;
      }
    } finally {
      if (!_disposed && version == _version) {
        saving.remove(key);
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_version;
    session.removeListener(_sessionChanged);
    super.dispose();
  }
}
