import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/mobile_sheet.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../weather/presentation/weather_format.dart';
import '../view_models/connection_view_model.dart';

class ConnectionView extends StatefulWidget {
  const ConnectionView({super.key, required this.model, this.inSheet = false});
  final ConnectionViewModel model;
  final bool inSheet;
  @override
  State<ConnectionView> createState() => _ConnectionViewState();
}

class _ConnectionViewState extends State<ConnectionView> {
  DateTime? _checkedAt;

  Future<void> _check() async {
    await widget.model.check();
    if (mounted) setState(() => _checkedAt = DateTime.now());
  }

  Widget _webStatus(BuildContext context) {
    final model = widget.model;
    final (status, icon, color) = switch ((
      model.busy,
      model.error,
      model.healthy,
    )) {
      (true, _, _) => (
        'Đang kiểm tra…',
        Icons.sync_rounded,
        FluidColors.primary,
      ),
      (false, Object(), _) => (
        'Chưa kết nối được',
        Icons.wifi_off_rounded,
        FluidColors.error,
      ),
      (false, null, true) => (
        'API phản hồi bình thường',
        Icons.check_circle_outline_rounded,
        FluidColors.success,
      ),
      (false, null, false) => (
        'API trả trạng thái bất thường',
        Icons.warning_amber_rounded,
        FluidColors.warning,
      ),
      _ => ('Chưa kiểm tra', Icons.network_check_rounded, FluidColors.primary),
    };
    return FluidContent(
      maxWidth: 920,
      child: ListView(
        padding: const EdgeInsets.symmetric(
          vertical: 24,
        ).withBottomInsetOf(context),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Cá nhân'),
            ),
          ),
          const SizedBox(height: 8),
          const FluidPageHeader(title: 'Kiểm tra kết nối'),
          const SizedBox(height: 20),
          FluidSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: SizedBox.square(
                          dimension: 42,
                          child: Icon(icon, color: color, size: 21),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(child: FluidSectionTitle(status)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  model.origin,
                  style: const TextStyle(color: FluidColors.secondary),
                ),
                if (_checkedAt != null && !model.busy)
                  Text(
                    'Kiểm tra lúc ${WeatherFormat.timestamp(_checkedAt!, 'Asia/Ho_Chi_Minh')} · giờ Việt Nam',
                  ),
                const SizedBox(height: 12),
                const Text(
                  'Phép kiểm tra đo phản hồi của máy chủ FloodAI. Dữ liệu dự báo được cung cấp bởi dịch vụ riêng.',
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: model.busy ? null : _check,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Kiểm tra kết nối'),
                ),
              ],
            ),
          ),
          const FluidFooter(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    widget.model.dispose();
    super.dispose();
  }

  Widget _mobileStatus(BuildContext context) {
    final model = widget.model;
    final (title, icon, color) = switch ((
      model.busy,
      model.error,
      model.healthy,
    )) {
      (true, _, _) => (
        'Đang kiểm tra…',
        Icons.sync_rounded,
        MobileColors.primary,
      ),
      (false, Object(), _) => (
        'Chưa kết nối được',
        Icons.wifi_off_rounded,
        MobileColors.error,
      ),
      (false, null, true) => (
        'Máy chủ đang phản hồi',
        Icons.check_circle_outline_rounded,
        Colors.teal,
      ),
      (false, null, false) => (
        'Máy chủ phản hồi bất thường',
        Icons.warning_amber_rounded,
        MobileColors.warning,
      ),
      _ => ('Chưa kiểm tra', Icons.wifi_rounded, MobileColors.primary),
    };
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, size: 22, color: color),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: _checkedAt != null && !model.busy
                ? Text(WeatherFormat.timestamp(_checkedAt!, 'Asia/Ho_Chi_Minh'))
                : null,
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: model.busy ? null : _check,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(
            model.error != null
                ? 'Thử lại'
                : _checkedAt == null
                ? 'Kiểm tra'
                : 'Kiểm tra lại',
          ),
        ),
      ],
    );
    if (widget.inSheet) {
      return MobileSheetContent(
        title: const Text('Kiểm tra kết nối'),
        content: content,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(
        MobileSpec.margin,
      ).withBottomInsetOf(context),
      children: [content],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) => widget.inSheet
        ? _mobileStatus(context)
        : Scaffold(
            appBar: kIsWeb
                ? null
                : AppBar(title: const Text('Kiểm tra kết nối')),
            body: kIsWeb
                ? _webStatus(context)
                : isFloodMobile
                ? _mobileStatus(context)
                : AsyncBody(
                    model: widget.model,
                    child: ListView(
                      padding: const EdgeInsets.all(
                        16,
                      ).withBottomInsetOf(context),
                      children: [
                        SelectableText('Backend: ${widget.model.origin}'),
                        const SizedBox(height: 16),
                        const Text(
                          'Health kiểm tra tiến trình API. Kết quả này chưa xác nhận database hoặc worker ML.',
                        ),
                        if (widget.model.healthy != null)
                          Text(
                            widget.model.healthy!
                                ? 'Backend phản hồi bình thường.'
                                : 'Backend trả trạng thái khác Healthy.',
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: widget.model.busy
                              ? null
                              : widget.model.check,
                          child: const Text('Kiểm tra backend'),
                        ),
                      ],
                    ),
                  ),
          ),
  );
}
