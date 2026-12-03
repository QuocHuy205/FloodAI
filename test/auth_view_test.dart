import 'dart:async';
import 'dart:convert';

import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/auth/views/auth_hero.dart';
import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

Finder control(String name) => find.byKey(ValueKey('auth-$name'));

String? heading(WidgetTester tester) =>
    tester.widget<Text>(control('heading')).data;

Future<AppDependencies> openAuth(
  WidgetTester tester,
  FutureOr<http.Response> Function(http.Request) transport, {
  bool fromAreaDetail = false,
}) async {
  final dependencies = AppDependencies(
    ApiClient(
      AppConfig('https://fixture.invalid'),
      transport: MockClient((request) async => transport(request)),
    ),
    store: MemoryTokenStore(),
    locationStore: MemoryWeatherSelectionStore(),
  );
  addTearDown(dependencies.dispose);
  await dependencies.session.restore();
  await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('tab-1')));
  await tester.pumpAndSettle();
  if (fromAreaDetail) {
    await tester.tap(find.text('Khám phá khu vực'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('area-result-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('overview-follow')));
  } else {
    await tester.tap(find.text('Đăng nhập'));
  }
  await tester.pumpAndSettle();
  return dependencies;
}

EditableText editable(WidgetTester tester, String field) =>
    tester.widget<EditableText>(
      find.descendant(of: control(field), matching: find.byType(EditableText)),
    );

Future<void> tapControl(WidgetTester tester, String name) async {
  await tester.ensureVisible(control(name));
  await tester.tap(control(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('registration shows inline rules and advances to login', (
    tester,
  ) async {
    final payloads = <Object?>[];
    await openAuth(tester, (request) {
      if (request.url.path.endsWith('/auth/register')) {
        payloads.add(jsonDecode(request.body));
        if (payloads.length == 1) return flowReply({}, 409);
        return flowReply(accountJson, 201);
      }
      return flowReply([]);
    });
    await tester.enterText(control('email'), 'guest@example.com');
    await tapControl(tester, 'switch');
    expect(heading(tester), 'Tạo tài khoản');
    expect(editable(tester, 'email').controller.text, 'guest@example.com');
    await tester.enterText(control('name'), 'Người kiểm thử');
    await tester.enterText(control('password'), 'too-short');
    expect(editable(tester, 'password').obscureText, isTrue);
    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pumpAndSettle();
    expect(editable(tester, 'password').obscureText, isFalse);
    await tester.tap(find.byTooltip('Ẩn mật khẩu'));
    await tester.pumpAndSettle();
    expect(editable(tester, 'password').obscureText, isTrue);
    await tapControl(tester, 'submit');
    expect(find.text('Mật khẩu cần ít nhất 12 ký tự.'), findsOneWidget);
    expect(payloads, isEmpty);

    await tester.enterText(control('password'), 'register-fixture-password');
    await tapControl(tester, 'submit');
    expect(find.textContaining('Email này đã có tài khoản'), findsOneWidget);
    expect(editable(tester, 'name').controller.text, 'Người kiểm thử');
    expect(
      editable(tester, 'password').controller.text,
      'register-fixture-password',
    );
    await tapControl(tester, 'submit');
    expect(heading(tester), 'Đăng nhập');
    expect(find.textContaining('Đăng ký thành công'), findsOneWidget);
    expect(editable(tester, 'email').controller.text, 'guest@example.com');
    expect(editable(tester, 'password').controller.text, isEmpty);
    expect(payloads.last, {
      'email': 'guest@example.com',
      'password': 'register-fixture-password',
      'displayName': 'Người kiểm thử',
    });
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('login retries preserve fields and return to area detail', (
    tester,
  ) async {
    var attempts = 0;
    final lastAttempt = Completer<http.Response>();
    final dependencies = await openAuth(tester, (request) {
      if (request.url.path.endsWith('/areas')) {
        return flowReply([areaJson(1)]);
      }
      if (request.url.path.endsWith('/auth/login')) {
        attempts++;
        if (attempts == 1) throw http.ClientException('private diagnostics');
        if (attempts == 2) {
          return flowReply({'detail': 'private diagnostics'}, 401);
        }
        return lastAttempt.future;
      }
      return flowReply([]);
    }, fromAreaDetail: true);
    expect(find.byType(AppBottomNavigation), findsNothing);
    await tester.enterText(control('email'), 'guest@example.com');
    await tester.enterText(control('password'), 'login-fixture');
    await tapControl(tester, 'submit');
    expect(find.textContaining('Không thể kết nối'), findsOneWidget);
    expect(find.textContaining('private diagnostics'), findsNothing);
    expect(editable(tester, 'password').controller.text, 'login-fixture');
    await tapControl(tester, 'submit');
    expect(
      find.textContaining('Email hoặc mật khẩu chưa đúng'),
      findsOneWidget,
    );
    expect(editable(tester, 'email').controller.text, 'guest@example.com');

    await tester.ensureVisible(control('submit'));
    await tester.tap(control('submit'));
    await tester.pump(const Duration(milliseconds: 240));
    expect(find.text('Đang đăng nhập…'), findsOneWidget);
    expect(tester.widget<FilledButton>(control('submit')).onPressed, isNull);
    await tester.tap(control('submit'));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));
    expect(attempts, 3);
    expect(heading(tester), 'Đăng nhập');
    lastAttempt.complete(
      flowReply({
        'accessToken': 'login-fixture-token',
        'expiresAt': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
        'user': accountJson,
      }),
    );
    await tester.pumpAndSettle();
    expect(dependencies.session.user?.id, 7);
    final bar = find.byType(AppBottomNavigation);
    expect(tester.widget<AppBottomNavigation>(bar).selectedIndex, 1);
    expect(find.byKey(const ValueKey('area-overview-1')), findsOneWidget);

    await dependencies.session.clear();
    await tester.pumpAndSettle();
    expect(tester.widget<AppBottomNavigation>(bar).selectedIndex, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('small screen supports large type, keyboard and guest back', (
    tester,
  ) async {
    await openAuth(tester, (_) => flowReply([]));
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();

    await tapControl(tester, 'switch');
    expect(heading(tester), 'Tạo tài khoản');
    await tester.ensureVisible(control('email'));
    await tester.tap(control('email'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.widget<AuthHero>(find.byType(AuthHero)).compact, isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(editable(tester, 'password').focusNode.hasFocus, isTrue);
    await tester.ensureVisible(control('submit'));
    expect(tester.getBottomRight(control('submit')).dy, lessThanOrEqualTo(380));
    expect(tester.takeException(), isNull);
    FocusManager.instance.primaryFocus?.unfocus();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(heading(tester), 'Đăng nhập');
    await tapControl(tester, 'guest');
    expect(find.byType(AuthHero), findsNothing);
    expect(
      tester
          .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
          .selectedIndex,
      1,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
