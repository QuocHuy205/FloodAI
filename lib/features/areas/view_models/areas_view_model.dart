import 'dart:async';
import '../../../core/state/view_model.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';

class AreasViewModel extends ViewModel {
  AreasViewModel(this._repository);
  final AreasRepository _repository;
  List<Area> areas = [];
  String query = '';
  bool weatherOnly = false;
  Timer? _debounce;

  Future<void> search(String text, {bool weatherOnly = false}) {
    _debounce?.cancel();
    query = text.trim();
    this.weatherOnly = weatherOnly;
    areas = [];
    return load(
      () => _repository.list(search: query, weatherOnly: weatherOnly),
      (result) => areas = result,
    );
  }

  void changeQuery(String text, {bool weatherOnly = false}) {
    _debounce?.cancel();
    invalidate(); // Discard in-flight results immediately, including during debounce.
    query = text.trim();
    this.weatherOnly = weatherOnly;
    areas = [];
    busy = true;
    notifyListeners();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => search(query, weatherOnly: weatherOnly),
    );
  }

  Future<void> retry() => search(query, weatherOnly: weatherOnly);
  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
