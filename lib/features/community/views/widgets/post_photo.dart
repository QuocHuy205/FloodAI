import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/data_state.dart';
import '../../repositories/community_repository.dart';
import '../../view_models/post_photo_view_model.dart';

class PostPhoto extends StatefulWidget {
  const PostPhoto({
    super.key,
    required this.repository,
    required this.postId,
    required this.mediaId,
    this.thumbnail = true,
    this.loadPreview,
    this.onOpen,
    this.flushEdges = false,
  });
  final CommunityRepository repository;
  final int postId, mediaId;
  final bool thumbnail;
  final Future<Uint8List> Function()? loadPreview;
  final VoidCallback? onOpen;
  final bool flushEdges;
  @override
  State<PostPhoto> createState() => _PostPhotoState();
}

class _PostPhotoState extends State<PostPhoto> {
  late PostPhotoViewModel model;
  void initialize() {
    model = PostPhotoViewModel(widget.postId, widget.mediaId, widget.repository)
      ..refresh(loadPreview: widget.loadPreview);
  }

  @override
  void initState() {
    super.initState();
    initialize();
  }

  @override
  void didUpdateWidget(covariant PostPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId ||
        oldWidget.mediaId != widget.mediaId ||
        oldWidget.repository != widget.repository) {
      model.dispose();
      initialize();
    }
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  Widget failure() => Container(
    color: kIsWeb
        ? Theme.of(context).colorScheme.surfaceContainer
        : AppColors.surfaceSecondary,
    child: DataState(
      title: 'Chưa tải được ảnh',
      message: 'Nội dung bài viết vẫn có thể đọc.',
      action: model.busy ? null : model.refresh,
    ),
  );
  Widget picture() {
    final image = Image.memory(
      model.bytes!,
      width: double.infinity,
      height: widget.thumbnail ? double.infinity : null,
      fit: BoxFit.cover,
      cacheWidth: 1024,
      semanticLabel: 'Ảnh do tác giả đính kèm',
      frameBuilder: (context, child, frame, sync) => frame == null
          ? const AspectRatio(
              aspectRatio: 16 / 9,
              child: SkeletonBlock(height: 160),
            )
          : child,
      errorBuilder: (_, error, stack) => Center(
        child: IconButton(
          tooltip: 'Ảnh không hợp lệ. Tải lại ảnh',
          onPressed: model.refresh,
          icon: const Icon(AppIcons.wifiOffOutlined),
        ),
      ),
    );
    final rendered = widget.thumbnail && !kIsWeb
        ? AspectRatio(aspectRatio: isFloodMobile ? 4 / 3 : 16 / 9, child: image)
        : image;
    if (widget.onOpen == null) return rendered;
    if (isFloodMobile) {
      return Semantics(
        button: true,
        label: 'Xem ảnh đính kèm toàn màn hình',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onOpen,
          child: rendered,
        ),
      );
    }
    return GestureDetector(
      onTap: widget.onOpen,
      child: Stack(
        children: [
          rendered,
          Positioned(
            right: 8,
            bottom: 8,
            child: FilledButton.icon(
              onPressed: widget.onOpen,
              icon: const Icon(AppIcons.zoomIn, size: 20),
              label: const Text('Xem ảnh lớn'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final photo = model.error != null
          ? failure()
          : model.bytes == null
          ? isFloodMobile && widget.thumbnail
                ? AspectRatio(
                    aspectRatio: 4 / 3,
                    child: const SkeletonBlock(height: 160),
                  )
                : kIsWeb && widget.thumbnail
                ? const SkeletonBlock(height: 160)
                : const AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Center(child: CircularProgressIndicator()),
                  )
          : picture();
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.flushEdges ? 0 : 12),
        child: kIsWeb && widget.thumbnail
            ? LayoutBuilder(
                builder: (_, constraints) => SizedBox(
                  width: double.infinity,
                  height: (constraints.maxWidth * .52).clamp(154.0, 390.0),
                  child: photo,
                ),
              )
            : photo,
      );
    },
  );
}
