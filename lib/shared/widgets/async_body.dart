import 'package:flutter/material.dart';
import '../../core/state/view_model.dart';

class AsyncBody extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.model,
    required this.child,
    this.retry,
  });
  final ViewModel model;
  final Widget child;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (model.busy) const LinearProgressIndicator(),
      if (model.error != null)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                model.error!.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              if (retry != null)
                TextButton(onPressed: retry, child: const Text('Thử lại')),
            ],
          ),
        ),
      Expanded(child: child),
    ],
  );
}
