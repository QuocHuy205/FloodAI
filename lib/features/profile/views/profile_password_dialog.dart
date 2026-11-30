import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';

class ProfilePasswordDialog extends StatefulWidget {
  const ProfilePasswordDialog({super.key, required this.session});

  final SessionController session;

  @override
  State<ProfilePasswordDialog> createState() => _ProfilePasswordDialogState();
}

class _ProfilePasswordDialogState extends State<ProfilePasswordDialog> {
  final _form = GlobalKey<FormState>();
  var _current = '', _next = '';
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.session.changePassword(_current, _next);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Đã đổi mật khẩu. Vui lòng đăng nhập lại.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException && error.kind == ApiErrorKind.validation
            ? 'Kiểm tra lại mật khẩu hiện tại.'
            : 'Chưa thể đổi mật khẩu. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Đổi mật khẩu'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              obscureText: true,
              maxLength: 128,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu hiện tại',
                counterText: '',
              ),
              validator: (value) =>
                  value?.isNotEmpty == true ? null : 'Nhập mật khẩu hiện tại.',
              onChanged: (value) => _current = value,
            ),
            const SizedBox(height: 16),
            TextFormField(
              obscureText: true,
              maxLength: 128,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu mới',
                helperText: 'Từ 12 đến 128 ký tự',
                counterText: '',
              ),
              validator: (value) => (value?.length ?? 0) >= 12
                  ? null
                  : 'Mật khẩu mới cần ít nhất 12 ký tự.',
              onChanged: (value) => _next = value,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
        ),
      ],
    ),
  );
}
