import 'dart:convert';

import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/profile/views/profile_password_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

void main() {
  testWidgets(
    'password dialog retains input on failure and clears session on success',
    (tester) async {
      final store = MemoryTokenStore()..value = 'password-test-session';
      final changes = <Object?>[];
      final fixture = AppDependencies(
        ApiClient(
          AppConfig('https://fixture.invalid'),
          transport: MockClient((request) async {
            if (request.url.path == '/api/v1/me') return flowReply(accountJson);
            if (request.url.path == '/api/v1/auth/change-password') {
              changes.add(jsonDecode(request.body));
              return changes.length == 1
                  ? flowReply({}, 400)
                  : jsonReply('', 204);
            }
            return flowReply({}, 404);
          }),
        ),
        store: store,
      );
      addTearDown(fixture.dispose);
      await fixture.session.restore();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      ProfilePasswordDialog(session: fixture.session),
                ),
                child: const Text('Đổi mật khẩu'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Đổi mật khẩu'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'current-password');
      await tester.enterText(fields.last, 'new-fixture-password');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Kiểm tra lại mật khẩu hiện tại.'), findsOneWidget);
      expect(fixture.session.user?.id, 7);
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePasswordDialog), findsNothing);
      expect(changes, [
        for (var i = 0; i < 2; i++)
          {
            'currentPassword': 'current-password',
            'newPassword': 'new-fixture-password',
          },
      ]);
      expect(store.value, isNull);
      expect(fixture.session.user, isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
