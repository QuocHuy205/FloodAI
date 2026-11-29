import 'package:flutter/foundation.dart';
import '../network/api_exception.dart';

abstract class ViewModel extends ChangeNotifier {
  bool _disposed = false;
  bool busy = false;
  ApiException? error;
  int _version = 0;

  /// Superseded loads cannot overwrite newer selections or disposed views.
  Future<void> load<T>(
    Future<T> Function() fetch,
    void Function(T) apply,
  ) async {
    final version = ++_version;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await fetch();
      if (!_disposed && version == _version) apply(result);
    } on ApiException catch (e) {
      if (!_disposed && version == _version) error = e;
    } catch (_) {
      if (!_disposed && version == _version) {
        error = const ApiException(
          ApiErrorKind.invalidResponse,
          'Dữ liệu backend chưa tương thích với ứng dụng.',
        );
      }
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void invalidate() {
    ++_version;
    busy = false;
    error = null;
  }

  @override
  void dispose() {
    _disposed = true;
    ++_version;
    super.dispose();
  }
}
