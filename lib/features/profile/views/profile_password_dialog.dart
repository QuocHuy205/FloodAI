import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/mobile_sheet.dart';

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
  bool _showCurrent = false, _showNext = false;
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

  Widget _visibility(bool visible, String field, VoidCallback toggle) =>
      IconButton(
        tooltip: '${visible ? 'Ẩn' : 'Hiện'} $field',
        onPressed: _saving ? null : toggle,
        icon: Icon(
          visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final title = kIsWeb
        ? const FluidDialogHeading(
            title: 'Đổi mật khẩu',
            icon: Icons.lock_outline_rounded,
          )
        : isFloodMobile
        ? const Text(
            'Đổi mật khẩu',
            style: TextStyle(fontWeight: FontWeight.w700),
          )
        : const Text('Đổi mật khẩu');
    final content = SizedBox(
      width: kIsWeb ? 384 : null,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              obscureText: !_showCurrent,
              maxLength: 128,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Mật khẩu hiện tại',
                floatingLabelBehavior: kIsWeb || isFloodMobile
                    ? FloatingLabelBehavior.always
                    : null,
                counterText: '',
                prefixIcon: kIsWeb || isFloodMobile
                    ? const Icon(Icons.lock_outline_rounded, size: 18)
                    : null,
                suffixIcon: kIsWeb || isFloodMobile
                    ? _visibility(
                        _showCurrent,
                        'mật khẩu hiện tại',
                        () => setState(() => _showCurrent = !_showCurrent),
                      )
                    : null,
              ),
              validator: (value) =>
                  value?.isNotEmpty == true ? null : 'Nhập mật khẩu hiện tại.',
              onChanged: (value) => _current = value,
            ),
            const SizedBox(height: 16),
            TextFormField(
              obscureText: !_showNext,
              maxLength: 128,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Mật khẩu mới',
                floatingLabelBehavior: kIsWeb || isFloodMobile
                    ? FloatingLabelBehavior.always
                    : null,
                helperText: 'Từ 12 đến 128 ký tự',
                counterText: '',
                prefixIcon: kIsWeb || isFloodMobile
                    ? const Icon(Icons.lock_outline_rounded, size: 18)
                    : null,
                suffixIcon: kIsWeb || isFloodMobile
                    ? _visibility(
                        _showNext,
                        'mật khẩu mới',
                        () => setState(() => _showNext = !_showNext),
                      )
                    : null,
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
    );
    final actions = <Widget>[
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _saving ? null : _submit,
        child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
      ),
    ];
    return PopScope<void>(
      canPop: !_saving,
      child: isFloodMobile
          ? MobileSheetContent(title: title, content: content, actions: actions)
          : AlertDialog(
              scrollable: true,
              title: title,
              content: content,
              actions: actions,
            ),
    );
  }
}
