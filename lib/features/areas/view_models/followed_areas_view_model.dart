import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../weather/models/weather.dart';
import '../../weather/repositories/weather_repository.dart';
import '../models/followed_area.dart';
import '../repositories/areas_repository.dart';

class FollowedAreaRow {
  FollowedAreaRow(this.follow);
  final FollowedArea follow;
  CurrentWeather? weather;
  ApiException? error;
  bool loading = true;
}

class FollowedAreasViewModel extends ChangeNotifier {
  FollowedAreasViewModel(this._areas, this._weather, this.session) {
    session.addListener(_sessionChanged);
    _sessionChanged();
  }
  final AreasRepository _areas;
  final WeatherRepository _weather;
  final SessionController session;
  List<FollowedAreaRow> rows = [];
  Set<int> _confirmedIds = {};
  Set<int> get followedIds => Set.unmodifiable(_confirmedIds);
  bool loading = false, mutating = false;
  ApiException? error;
  String? mutationError;
  int? _owner;
  int _generation = -1, _request = 0, _identity = 0;
  bool _disposed = false;
  bool get signedIn => !session.restoring && session.user != null;

  void _sessionChanged() {
    final owner = signedIn ? session.user!.id : null;
    if (_owner == owner && _generation == session.generation) return;
    _owner = owner;
    _generation = session.generation;
    _identity++;
    _request++;
    rows = [];
    _confirmedIds = {};
    error = null;
    mutationError = null;
    loading = mutating = false;
    notifyListeners();
    if (signedIn) unawaited(refresh());
  }

  bool _valid(int identity) =>
      !_disposed &&
      signedIn &&
      _identity == identity &&
      session.generation == _generation &&
      session.user!.id == _owner;

  static ApiException _exception(Object e) => e is ApiException
      ? e
      : const ApiException(
          ApiErrorKind.invalidResponse,
          'Dữ liệu chưa tương thích. Vui lòng thử lại.',
        );

  Future<void> refresh() async {
    if (!signedIn || _disposed || mutating) return;
    await _reload();
  }

  Future<void> _reload() async {
    final identity = _identity, request = ++_request;
    loading = true;
    error = null;
    // Refresh invalidates previous row requests, even when the new list fails.
    for (final row in rows.where((r) => r.loading)) {
      row.loading = false;
      row.error = const ApiException(
        ApiErrorKind.unavailable,
        'Chưa tải xong thời tiết. Vui lòng thử lại.',
      );
    }
    notifyListeners();
    try {
      final values = await _areas.followed();
      if (!_valid(identity) || request != _request) return;
      rows = values.map(FollowedAreaRow.new).toList();
      _confirmedIds = values.map((v) => v.area.id).toSet();
      // Bound provider traffic; each row can fail and retry independently.
      unawaited(_loadWeather(rows.toList(), identity, request));
    } catch (e) {
      if (_valid(identity) && request == _request) error = _exception(e);
    } finally {
      if (_valid(identity) && request == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadWeather(
    List<FollowedAreaRow> values,
    int identity,
    int request,
  ) async {
    for (var start = 0; start < values.length; start += 4) {
      if (!_valid(identity) || request != _request) return;
      await Future.wait(values.skip(start).take(4).map(retryWeather));
    }
  }

  Future<void> retryWeather(FollowedAreaRow row) async {
    if (_disposed || !signedIn || !rows.contains(row)) return;
    final identity = _identity, request = _request;
    row.loading = true;
    row.error = null;
    notifyListeners();
    try {
      final weather = await _weather.current(row.follow.area.id);
      if (!_valid(identity) || request != _request || !rows.contains(row)) {
        return;
      }
      if (weather.areaId != row.follow.area.id) {
        throw const ApiException(
          ApiErrorKind.invalidResponse,
          'Phản hồi thời tiết không khớp khu vực.',
        );
      }
      row.weather = weather;
    } catch (e) {
      if (_valid(identity) && request == _request && rows.contains(row)) {
        row.error = _exception(e);
      }
    } finally {
      if (_valid(identity) && request == _request && rows.contains(row)) {
        row.loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> follow(int id) => _change(id, removing: false);
  Future<bool> unfollow(int id) => _change(id, removing: true);

  /// Capture an undo while its owner is known. Old snackbars must never write
  /// with a different user's session after logout or token replacement.
  Future<bool> Function() undoFor(int id) {
    final identity = _identity;
    return () async => _valid(identity) ? follow(id) : false;
  }

  Future<bool> _change(int id, {required bool removing}) async {
    if (!signedIn || _disposed || mutating) return false;
    if (!removing && _confirmedIds.contains(id)) return false;
    final identity = _identity;
    mutating = true;
    mutationError = null;
    ++_request; // A pending list must not resurrect a removed row.
    loading = false;
    for (final row in rows.where((r) => r.loading)) {
      row.loading = false;
      row.error = const ApiException(
        ApiErrorKind.unavailable,
        'Chưa tải xong thời tiết. Vui lòng thử lại.',
      );
    }
    notifyListeners();
    try {
      if (removing) {
        await _areas.unfollow(id);
      } else {
        await _areas.follow(id);
      }
      if (!_valid(identity)) return false;
      if (removing) {
        _confirmedIds.remove(id);
        rows = rows.where((r) => r.follow.area.id != id).toList();
      } else {
        _confirmedIds.add(id);
      }
      // Write success and reload failure are separate outcomes. Do not repeat
      // a successful write just because GET fails, or invent followedAt.
      await _reload();
      return _valid(identity);
    } catch (e) {
      if (_valid(identity)) mutationError = _exception(e).message;
      return false;
    } finally {
      if (_valid(identity)) {
        mutating = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_request;
    session.removeListener(_sessionChanged);
    super.dispose();
  }
}
