import '../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class DataState extends StatelessWidget {
  const DataState({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.infoOutline,
    this.action,
    this.actionLabel = 'Thử lại',
    this.onPhoto = false,
  });
  final String title, message, actionLabel;
  final IconData icon;
  final VoidCallback? action;
  final bool onPhoto;
  @override
  Widget build(BuildContext context) {
    final color = onPhoto ? Colors.white : AppColors.text;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(title, style: AppTypography.title.copyWith(color: color)),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTypography.secondary.copyWith(color: color),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: onPhoto
                    ? FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.weatherAction,
                      )
                    : null,
                onPressed: action,
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class InlineNotice extends StatelessWidget {
  const InlineNotice({
    super.key,
    required this.message,
    this.action,
    this.onPhoto = false,
  });
  final String message;
  final VoidCallback? action;
  final bool onPhoto;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: onPhoto
            ? AppColors.weatherBackdrop.withValues(alpha: .8)
            : AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: AppTypography.secondary.copyWith(
              color: onPhoto ? Colors.white : AppColors.text,
            ),
          ),
          if (action != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: onPhoto ? Colors.white : AppColors.primary,
                minimumSize: const Size(48, 48),
              ),
              onPressed: action,
              child: const Text('Thử lại'),
            ),
        ],
      ),
    ),
  );
}

class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    super.key,
    required this.height,
    this.width,
    this.onPhoto = false,
  });
  final double height;
  final double? width;
  final bool onPhoto;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: onPhoto ? Colors.white.withValues(alpha: .16) : AppColors.border,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}
