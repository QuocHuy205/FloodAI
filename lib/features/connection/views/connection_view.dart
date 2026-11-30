import 'package:flutter/material.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/async_body.dart';
import '../view_models/connection_view_model.dart';

class ConnectionView extends StatefulWidget {
  const ConnectionView({super.key, required this.model});
  final ConnectionViewModel model;
  @override
  State<ConnectionView> createState() => _ConnectionViewState();
}

class _ConnectionViewState extends State<ConnectionView> {
  @override
  void dispose() {
    widget.model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Kiểm tra kết nối')),
      body: AsyncBody(
        model: widget.model,
        child: ListView(
          padding: const EdgeInsets.all(16).withBottomInsetOf(context),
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
              onPressed: widget.model.busy ? null : widget.model.check,
              child: const Text('Kiểm tra backend'),
            ),
          ],
        ),
      ),
    ),
  );
}
