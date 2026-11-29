import 'package:flutter/material.dart';
import '../../../shared/widgets/async_body.dart';
import '../view_models/auth_view_model.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key, required this.model});
  final AuthViewModel model;
  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(),
      _password = TextEditingController(),
      _name = TextEditingController();
  bool register = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) => AsyncBody(
      model: widget.model,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              register ? 'Tạo tài khoản FloodAI' : 'Đăng nhập FloodAI',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            if (register) ...[
              TextFormField(
                controller: _name,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Tên hiển thị'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nhập tên hiển thị.' : null,
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              maxLength: 254,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) =>
                  v == null ||
                      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
                  ? 'Email chưa hợp lệ.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: true,
              maxLength: 128,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Mật khẩu'),
              validator: (v) => v == null || v.isEmpty
                  ? 'Nhập mật khẩu.'
                  : register && v.length < 12
                  ? 'Mật khẩu cần ít nhất 12 ký tự.'
                  : null,
            ),
            const SizedBox(height: 16),
            if (widget.model.message != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(widget.model.message!),
              ),
            FilledButton(
              onPressed: widget.model.busy
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      if (register) {
                        await widget.model.register(
                          _email.text,
                          _password.text,
                          _name.text,
                        );
                      } else {
                        await widget.model.login(_email.text, _password.text);
                      }
                      _password.clear();
                    },
              child: Text(register ? 'Đăng ký' : 'Đăng nhập'),
            ),
            TextButton(
              onPressed: widget.model.busy
                  ? null
                  : () => setState(() {
                      register = !register;
                      widget.model.message = null;
                    }),
              child: Text(
                register
                    ? 'Đã có tài khoản? Đăng nhập'
                    : 'Chưa có tài khoản? Đăng ký',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
