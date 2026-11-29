import '../../../core/network/api_client.dart';
import '../../../core/state/view_model.dart';

class ConnectionViewModel extends ViewModel {
  ConnectionViewModel(this._api);
  final ApiClient _api;
  bool? healthy;
  String get origin => _api.config.baseUri.toString();
  Future<void> check() => load(_api.health, (result) => healthy = result);
}
