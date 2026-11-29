import '../core/location/device_location.dart';
import '../features/weather/repositories/weather_selection_store.dart';
import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_controller.dart';
import '../core/session/token_store.dart';
import '../features/administration/repositories/admin_repository.dart';
import '../features/areas/repositories/areas_repository.dart';
import '../features/auth/repositories/auth_repository.dart';
import '../features/community/repositories/community_repository.dart';
import '../features/community/services/gallery_image_selector.dart';
import '../features/flow/repositories/flow_repository.dart';
import '../features/weather/repositories/weather_repository.dart';

/// Composition root. ViewModels receive repositories by constructor; no global
/// service locator and no network calls from Widgets.
class AppDependencies {
  AppDependencies(
    this.api, {
    TokenStore? store,
    GalleryImageSelector? gallery,
    DeviceLocationSource? deviceLocation,
    WeatherSelectionStore? locationStore,
  }) : gallery = gallery ?? GalleryImageSelector(),
       deviceLocation = deviceLocation ?? GeolocatorLocationSource(),
       locationStore = locationStore ?? SecureWeatherSelectionStore() {
    auth = AuthRepository(api);
    session = SessionController(api, auth, store ?? SecureTokenStore());
    areas = AreasRepository(api);
    weather = WeatherRepository(api);
    community = CommunityRepository(api);
    flow = FlowRepository(api);
    administration = AdminRepository(api);
  }
  factory AppDependencies.production() =>
      AppDependencies(ApiClient(AppConfig.fromEnvironment()));
  final ApiClient api;
  final DeviceLocationSource deviceLocation;
  final WeatherSelectionStore locationStore;
  final GalleryImageSelector gallery;
  late final AuthRepository auth;
  late final SessionController session;
  late final AreasRepository areas;
  late final WeatherRepository weather;
  late final CommunityRepository community;
  late final FlowRepository flow;
  late final AdminRepository administration;
  void dispose() {
    gallery.dispose();
    session.dispose();
    api.close();
  }
}
