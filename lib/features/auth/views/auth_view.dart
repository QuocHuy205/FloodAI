import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../view_models/auth_view_model.dart';
import 'auth_hero.dart';
import 'web_auth_layout.dart';

class AuthView extends StatefulWidget {
  const AuthView({
    super.key,
    required this.model,
    required this.register,
    required this.initialEmail,
    required this.hasPreviousAuthPage,
  });

  final AuthViewModel model;
  final bool register;
  final String initialEmail;
  final bool hasPreviousAuthPage;

  static const _loginRoute = '/auth/login';
  static const _registerRoute = '/auth/register';

  static Route<String> route(
    AuthViewModel model, {
    required bool reduceMotion,
    bool register = false,
    String initialEmail = '',
    bool hasPreviousAuthPage = false,
  }) {
    final duration = reduceMotion
        ? Duration.zero
        : kIsWeb
        ? FluidLayout.pageMotion
        : isFloodMobile
        ? MobileMotion.route
        : const Duration(milliseconds: 210);
    return PageRouteBuilder<String>(
      settings: RouteSettings(name: register ? _registerRoute : _loginRoute),
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (_, _, _) {
        final view = AuthView(
          model: model,
          register: register,
          initialEmail: initialEmail,
          hasPreviousAuthPage: hasPreviousAuthPage,
        );
        return isFloodMobile
            ? Theme(data: buildMobileTheme(), child: view)
            : view;
      },
      transitionsBuilder: (context, animation, _, child) {
        if (kIsWeb || reduceMotion || MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: eased,
          child: SlideTransition(
            position: eased.drive(
              Tween(begin: const Offset(0, .025), end: Offset.zero),
            ),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _nameFocus = FocusNode();
  bool get _register => widget.register;
  bool _showPassword = false;
  bool _openingPage = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _leaveAuth() {
    Navigator.of(context).popUntil(
      (route) =>
          route.settings.name != AuthView._loginRoute &&
          route.settings.name != AuthView._registerRoute,
    );
  }

  Future<void> _switchMode({bool keepFeedback = false}) async {
    if (widget.model.busy || _openingPage) return;
    FocusScope.of(context).unfocus();
    if (!keepFeedback) widget.model.clearFeedback();
    _password.clear();
    if (_showPassword) setState(() => _showPassword = false);
    final navigator = Navigator.of(context);
    if (widget.hasPreviousAuthPage) {
      navigator.pop(_email.text);
      return;
    }
    _openingPage = true;
    try {
      final email = await navigator.push(
        AuthView.route(
          widget.model,
          register: !_register,
          initialEmail: _email.text,
          hasPreviousAuthPage: true,
          reduceMotion: _reduceMotion(context),
        ),
      );
      if (mounted && email != null) _email.text = email;
    } finally {
      _openingPage = false;
    }
  }

  bool _reduceMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

  String? _validateName(String? value) =>
      value == null || value.trim().isEmpty ? 'Nhập tên hiển thị.' : null;

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Nhập địa chỉ email.';
    if (!_emailPattern.hasMatch(value.trim())) return 'Email chưa hợp lệ.';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Nhập mật khẩu.';
    if (_register && value.length < 12) return 'Mật khẩu cần ít nhất 12 ký tự.';
    return null;
  }

  Future<void> _submit() async {
    final model = widget.model;
    if (model.busy) return;
    if (!_form.currentState!.validate()) {
      if (_register && _validateName(_name.text) != null) {
        _nameFocus.requestFocus();
      } else if (_validateEmail(_email.text) != null) {
        _emailFocus.requestFocus();
      } else if (_validatePassword(_password.text) != null) {
        _passwordFocus.requestFocus();
      }
      return;
    }
    FocusScope.of(context).unfocus();

    if (_register) {
      await model.register(_email.text, _password.text, _name.text);
      if (!mounted || model.message == null) return;
      TextInput.finishAutofillContext();
      await _switchMode(keepFeedback: true);
    } else {
      await model.login(_email.text, _password.text);
      if (!mounted || model.session.user == null) return;
      TextInput.finishAutofillContext();
      _leaveAuth();
    }
  }

  bool _hasFieldError(String field) {
    final error = widget.model.error;
    return error?.kind == ApiErrorKind.validation &&
        error!.fieldErrors.keys.any(
          (key) => key.split('.').last.toLowerCase() == field.toLowerCase(),
        );
  }

  void _edited(String _) {
    if (widget.model.error != null) widget.model.clearFeedback();
  }

  Widget _animateSize(Widget child, Duration duration) {
    if (duration == Duration.zero) return child;
    return AnimatedSize(
      duration: duration,
      alignment: Alignment.topCenter,
      curve: Curves.easeOutCubic,
      child: child,
    );
  }

  String _errorText(ApiException error) => switch (error.kind) {
    ApiErrorKind.network => 'Không thể kết nối. Kiểm tra mạng rồi thử lại.',
    ApiErrorKind.timeout when _register =>
      'Chưa xác nhận được kết quả đăng ký. Hãy thử đăng nhập trước khi đăng ký lại.',
    ApiErrorKind.timeout =>
      'Kết nối mất quá nhiều thời gian. Vui lòng thử lại.',
    ApiErrorKind.unauthorized || ApiErrorKind.forbidden when !_register =>
      'Email hoặc mật khẩu chưa đúng, hoặc tài khoản không khả dụng.',
    ApiErrorKind.conflict when _register =>
      'Email này đã có tài khoản. Bạn có thể chuyển sang đăng nhập.',
    ApiErrorKind.validation => 'Kiểm tra lại thông tin đã nhập.',
    ApiErrorKind.rateLimited =>
      'Bạn đã thử nhiều lần. Vui lòng đợi một phút rồi thử lại.',
    _ =>
      _register
          ? 'Hiện chưa thể đăng ký. Vui lòng thử lại sau.'
          : 'Hiện chưa thể đăng nhập. Vui lòng thử lại sau.',
  };

  InputDecoration _decoration(
    String label,
    IconData icon, {
    String? helper,
    Widget? suffix,
  }) {
    if (kIsWeb || isFloodMobile) {
      return InputDecoration(
        hintText: switch (label) {
          'Email' => isFloodMobile ? 'ten@email.com' : 'you@example.com',
          'Tên hiển thị' => 'Nhập tên hiển thị',
          _ => 'Nhập mật khẩu',
        },
        hintStyle: TextStyle(
          color: isFloodMobile
              ? MobileColors.secondary
              : context.sky.onSurfaceVariant,
          fontSize: 14,
        ),
        helperText: helper,
        helperMaxLines: 3,
        errorMaxLines: 3,
        counterText: '',
        constraints: const BoxConstraints(minHeight: 50),
        prefixIcon: Icon(icon, size: 18),
        prefixIconColor: isFloodMobile
            ? WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? MobileColors.primary
                    : MobileColors.secondary,
              )
            : context.sky.onSurfaceVariant,
        suffixIcon: suffix,
      );
    }
    const radius = BorderRadius.all(Radius.circular(16));
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      errorMaxLines: 3,
      counterText: '',
      labelStyle: const TextStyle(
        color: AppColors.secondaryText,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
        return TextStyle(
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.error)
              ? AppColors.error
              : states.contains(WidgetState.focused)
              ? AppColors.primary
              : AppColors.secondaryText,
        );
      }),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      prefixIcon: Icon(icon, size: 22),
      prefixIconColor: AppColors.secondaryText,
      enabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFB9C9DA)),
      ),
      disabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.error, width: 2),
      ),
      suffixIcon: suffix,
    );
  }

  Widget _labeledField(String label, Widget field) => kIsWeb || isFloodMobile
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isFloodMobile ? 13 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Semantics(label: label, child: field),
          ],
        )
      : field;

  Widget _fields(bool busy, Duration motion) => AutofillGroup(
    onDisposeAction: AutofillContextAction.cancel,
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_register) ...[
            _labeledField(
              'Tên hiển thị',
              TextFormField(
                key: const ValueKey('auth-name'),
                controller: _name,
                focusNode: _nameFocus,
                enabled: !busy,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.nickname],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                style: AppTypography.body,
                decoration: _decoration('Tên hiển thị', Icons.person_outline),
                validator: _validateName,
                forceErrorText: _hasFieldError('displayName')
                    ? 'Kiểm tra tên hiển thị, tối đa 100 ký tự.'
                    : null,
                onChanged: _edited,
                onFieldSubmitted: (_) => _emailFocus.requestFocus(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _labeledField(
            'Email',
            TextFormField(
              key: const ValueKey('auth-email'),
              controller: _email,
              focusNode: _emailFocus,
              enabled: !busy,
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: _register
                  ? const [AutofillHints.email]
                  : const [AutofillHints.username, AutofillHints.email],
              autocorrect: false,
              enableSuggestions: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              style: AppTypography.body,
              decoration: _decoration('Email', Icons.mail_outline_rounded),
              validator: _validateEmail,
              forceErrorText: _hasFieldError('email')
                  ? 'Kiểm tra lại địa chỉ email.'
                  : null,
              onChanged: _edited,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _labeledField(
            'Mật khẩu',
            TextFormField(
              key: const ValueKey('auth-password'),
              controller: _password,
              focusNode: _passwordFocus,
              enabled: !busy,
              maxLength: 128,
              obscureText: !_showPassword,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autofillHints: _register
                  ? const [AutofillHints.newPassword]
                  : const [AutofillHints.password],
              autocorrect: false,
              enableSuggestions: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              style: AppTypography.body,
              decoration: _decoration(
                'Mật khẩu',
                Icons.lock_outline_rounded,
                helper: _register ? 'Mật khẩu từ 12 đến 128 ký tự' : null,
                suffix: IconButton(
                  tooltip: _showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                  onPressed: busy
                      ? null
                      : () => setState(() => _showPassword = !_showPassword),
                  icon: AnimatedSwitcher(
                    duration: motion,
                    child: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      key: ValueKey(_showPassword),
                      size: kIsWeb ? 18 : 22,
                    ),
                  ),
                ),
              ),
              validator: _validatePassword,
              forceErrorText: _hasFieldError('password')
                  ? 'Kiểm tra lại độ dài mật khẩu.'
                  : null,
              onChanged: _edited,
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _submitButton(bool busy, bool reduceMotion) => FilledButton(
    key: const ValueKey('auth-submit'),
    onPressed: busy ? null : _submit,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: kIsWeb ? null : const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      textStyle: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
      disabledBackgroundColor: AppColors.primaryContainer,
      disabledForegroundColor: AppColors.primary,
      elevation: kIsWeb || isFloodMobile ? 0 : 1,
    ),
    child: Row(
      children: [
        SizedBox(
          width: 22,
          child: busy && !reduceMotion
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        Expanded(
          child: Semantics(
            liveRegion: busy,
            child: Text(
              busy
                  ? (_register ? 'Đang đăng ký…' : 'Đang đăng nhập…')
                  : (_register ? 'Tạo tài khoản' : 'Đăng nhập'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        SizedBox(
          width: 22,
          child: kIsWeb || isFloodMobile
              ? null
              : const Icon(Icons.chevron_right, size: 22),
        ),
      ],
    ),
  );

  Widget _footer(bool busy) => Padding(
    padding: kIsWeb
        ? EdgeInsets.zero
        : const EdgeInsets.fromLTRB(16, 16, 16, 20),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          _register ? 'Đã có tài khoản?' : 'Chưa có tài khoản?',
          style: AppTypography.secondary.copyWith(
            color: kIsWeb
                ? context.sky.onSurfaceVariant
                : AppColors.secondaryText,
          ),
        ),
        TextButton(
          key: const ValueKey('auth-switch'),
          onPressed: busy ? null : _switchMode,
          child: Text(_register ? 'Đăng nhập' : 'Đăng ký'),
        ),
      ],
    ),
  );

  Widget _webBody(
    BuildContext context,
    bool busy,
    String? feedback,
    Duration motion,
  ) {
    return WebAuthLayout(
      busy: busy,
      register: _register,
      onLogin: _switchMode,
      form: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              _register ? 'Tạo tài khoản' : 'Đăng nhập',
              key: const ValueKey('auth-heading'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w600,
                letterSpacing: -.75,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _fields(busy, motion),
          _animateSize(
            feedback == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _AuthFeedback(
                      text: feedback,
                      error: widget.model.error != null,
                    ),
                  ),
            motion,
          ),
          const SizedBox(height: 20),
          _submitButton(busy, motion == Duration.zero),
          const SizedBox(height: 12),
          const Divider(),
          TextButton(
            key: const ValueKey('auth-guest'),
            onPressed: busy ? null : _leaveAuth,
            child: const Text('Tiếp tục với tư cách khách'),
          ),
          _footer(busy),
        ],
      ),
    );
  }

  Widget _mobileBody(
    BuildContext context,
    bool busy,
    String? feedback,
    Duration motion,
    bool compact,
  ) {
    final height = (MediaQuery.sizeOf(context).height * .29).clamp(
      168.0,
      263.0,
    );
    final safe = MediaQuery.paddingOf(context);
    final heroHeight = (compact ? 119.0 : height) + safe.top;
    return LayoutBuilder(
      builder: (context, viewport) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ColoredBox(
              color: const Color(0xFF244963),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthHero(
                    height: height,
                    compact: compact,
                    register: _register,
                    onBack: busy ? null : () => Navigator.maybePop(context),
                  ),
                  Container(
                    constraints: BoxConstraints(
                      minHeight: (viewport.maxHeight - heroHeight).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(27),
                      ),
                    ),
                    padding: EdgeInsets.fromLTRB(20, 23, 20, 12 + safe.bottom),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            _register ? 'Tạo tài khoản' : 'Đăng nhập',
                            key: const ValueKey('auth-heading'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineLarge
                                ?.copyWith(fontSize: 28, letterSpacing: -.5),
                          ),
                        ),
                        const SizedBox(height: 19),
                        _fields(busy, motion),
                        _animateSize(
                          feedback == null
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _AuthFeedback(
                                    text: feedback,
                                    error: widget.model.error != null,
                                  ),
                                ),
                          motion,
                        ),
                        const SizedBox(height: 19),
                        _submitButton(busy, motion == Duration.zero),
                        const SizedBox(height: 6),
                        TextButton(
                          key: const ValueKey('auth-guest'),
                          onPressed: busy ? null : _leaveAuth,
                          child: const Text('Tiếp tục với tư cách khách'),
                        ),
                        const Divider(),
                        _footer(busy),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = _reduceMotion(context);
    final motion = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compact = keyboard || screenHeight <= 600;
    final model = widget.model;
    final heroHeight = (screenHeight * .382).clamp(205.0, 345.0);
    final short = screenHeight < 740;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isFloodMobile
          ? AppSystemUi.light.copyWith(
              statusBarIconBrightness: Brightness.light,
            )
          : AppSystemUi.light,
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final busy = model.busy;
          final feedback = model.error != null
              ? _errorText(model.error!)
              : _register
              ? null
              : model.message;
          return PopScope<String>(
            canPop: !busy,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop && model.error != null) model.clearFeedback();
            },
            child: Scaffold(
              body: kIsWeb
                  ? _webBody(context, busy, feedback, motion)
                  : isFloodMobile
                  ? _mobileBody(context, busy, feedback, motion, compact)
                  : Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: MediaQuery.paddingOf(context).top,
                          child: const ColoredBox(color: AuthHero.sky),
                        ),
                        SafeArea(
                          child: LayoutBuilder(
                            builder: (context, viewport) => SingleChildScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: 480,
                                    minHeight: viewport.maxHeight,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          AuthHero(
                                            height: heroHeight,
                                            compact: compact,
                                            register: _register,
                                            onBack: busy
                                                ? null
                                                : () => Navigator.maybePop(
                                                    context,
                                                  ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.xl,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Semantics(
                                                  header: true,
                                                  child: Text(
                                                    _register
                                                        ? 'Đăng ký'
                                                        : 'Đăng nhập',
                                                    key: const ValueKey(
                                                      'auth-heading',
                                                    ),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .headlineLarge!
                                                        .copyWith(
                                                          fontSize: short
                                                              ? 28
                                                              : 31,
                                                          height: 1.18,
                                                          letterSpacing: -.7,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: AppSpacing.sm,
                                                ),
                                                Text(
                                                  _register
                                                      ? 'Tạo tài khoản để lưu khu vực và tham gia Cộng đồng.'
                                                      : 'Truy cập tài khoản để theo dõi và quản lý khu vực của bạn.',
                                                  style: AppTypography.body
                                                      .copyWith(
                                                        color: AppColors
                                                            .secondaryText,
                                                        fontSize: 15,
                                                        height: 1.4,
                                                      ),
                                                ),
                                                SizedBox(
                                                  height: compact
                                                      ? 16
                                                      : _register
                                                      ? 18
                                                      : 30,
                                                ),
                                                _fields(busy, motion),
                                                _animateSize(
                                                  feedback == null
                                                      ? const SizedBox(
                                                          width:
                                                              double.infinity,
                                                        )
                                                      : Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: AppSpacing
                                                                    .md,
                                                              ),
                                                          child: _AuthFeedback(
                                                            text: feedback,
                                                            error:
                                                                model.error !=
                                                                null,
                                                          ),
                                                        ),
                                                  motion,
                                                ),
                                                SizedBox(
                                                  height: compact || _register
                                                      ? 20
                                                      : 36,
                                                ),
                                                _submitButton(
                                                  busy,
                                                  reduceMotion,
                                                ),
                                                const SizedBox(
                                                  height: AppSpacing.xs,
                                                ),
                                                TextButton(
                                                  key: const ValueKey(
                                                    'auth-guest',
                                                  ),
                                                  onPressed: busy
                                                      ? null
                                                      : _leaveAuth,
                                                  style: TextButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.secondaryText,
                                                  ),
                                                  child: const Text(
                                                    'Tiếp tục với tư cách khách',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      _footer(busy),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _AuthFeedback extends StatelessWidget {
  const _AuthFeedback({required this.text, required this.error});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = kIsWeb
        ? (error ? context.sky.error : context.sky.primary)
        : error
        ? AppColors.error
        : AppColors.success;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            color.withValues(alpha: .06),
            kIsWeb ? context.sky.surface : AppColors.surface,
          ),
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  error ? Icons.error_outline : Icons.check_circle_outline,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(text, style: AppTypography.secondary)),
            ],
          ),
        ),
      ),
    );
  }
}
