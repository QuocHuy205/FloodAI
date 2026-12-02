import 'package:flood_ai/app/navigation/app_web_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = AppWebRouteParser();

  test(
    'each section and authentication page round-trips its Web address',
    () async {
      for (final (tab, section) in AppWebRouteParser.paths.indexed) {
        for (final (register, suffix) in [
          (null, ''),
          (false, '/dang-nhap'),
          (true, '/dang-ky'),
        ]) {
          final state = (tab: tab, register: register);
          final route = parser.restoreRouteInformation(state);
          expect(route.uri.path, '/$section$suffix');
          expect(await parser.parseRouteInformation(route), state);
        }
      }
      final unknown = RouteInformation(uri: Uri(path: '/unknown/dang-ky'));
      expect(await parser.parseRouteInformation(unknown), (
        tab: 0,
        register: null,
      ));
    },
  );

  test('browser navigation honors the current screen leave guard', () async {
    final router = AppWebRouter((_) => const SizedBox());
    addTearDown(router.dispose);
    const rivers = (tab: 3, register: null);
    router.restoreLocation = (_) async => false;
    await router.setNewRoutePath(rivers);
    expect(router.currentConfiguration.tab, 0);
    router.restoreLocation = (_) async => true;
    await router.setNewRoutePath(rivers);
    expect(router.currentConfiguration, rivers);
  });
}
