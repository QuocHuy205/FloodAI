import 'package:flutter/material.dart';
import '../../../shared/widgets/async_body.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../auth/views/auth_view.dart';
import '../view_models/profile_view_model.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.model,
    required this.auth,
    required this.openConnection,
  });
  final ProfileViewModel model;
  final AuthViewModel auth;
  final VoidCallback openConnection;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, model.session]),
    builder: (context, _) {
      final user = model.session.user;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cá nhân'),
          actions: [
            IconButton(
              onPressed: openConnection,
              tooltip: 'Kiểm tra kết nối',
              icon: const Icon(Icons.settings_ethernet),
            ),
          ],
        ),
        body: model.session.restoring
            ? const Center(child: CircularProgressIndicator())
            : user == null
            ? Column(
                children: [
                  if (model.session.restoreError != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(model.session.restoreError!.message),
                    ),
                  Expanded(child: AuthView(model: auth)),
                ],
              )
            : AsyncBody(
                model: model,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      user.displayName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(user.email),
                    Text(user.isAdmin ? 'Quản trị viên' : 'Thành viên'),
                    const SizedBox(height: 24),
                    FilledButton.tonal(
                      onPressed: model.busy
                          ? null
                          : () async {
                              final controller = TextEditingController(
                                text: user.displayName,
                              );
                              final value = await showDialog<String>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Đổi tên hiển thị'),
                                  content: TextField(
                                    controller: controller,
                                    maxLength: 100,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Hủy'),
                                    ),
                                    FilledButton(
                                      onPressed: () {
                                        if (controller.text.trim().isNotEmpty) {
                                          Navigator.pop(
                                            context,
                                            controller.text,
                                          );
                                        }
                                      },
                                      child: const Text('Lưu'),
                                    ),
                                  ],
                                ),
                              );
                              // Dialog route owns its transition; defer controller disposal until it is gone.
                              await Future<void>.delayed(
                                const Duration(milliseconds: 300),
                              );
                              controller.dispose();
                              if (value != null) await model.updateName(value);
                            },
                      child: const Text('Đổi tên hiển thị'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: model.busy ? null : model.logout,
                      child: const Text('Đăng xuất'),
                    ),
                  ],
                ),
              ),
      );
    },
  );
}
