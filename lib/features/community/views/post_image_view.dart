import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../repositories/community_repository.dart';
import '../view_models/post_photo_view_model.dart';

class PostImageView extends StatefulWidget {
  const PostImageView({
    super.key,
    required this.postId,
    required this.mediaId,
    required this.repository,
  });
  final int postId, mediaId;
  final CommunityRepository repository;
  @override
  State<PostImageView> createState() => _PostImageViewState();
}

class _PostImageViewState extends State<PostImageView> {
  late final model = PostPhotoViewModel(
    widget.postId,
    widget.mediaId,
    widget.repository,
  )..refresh();
  final transformation = TransformationController();
  @override
  void dispose() {
    model.dispose();
    transformation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Scaffold(
      backgroundColor: isFloodMobile ? const Color(0xFF0F1C2E) : null,
      appBar: AppBar(
        backgroundColor: isFloodMobile ? const Color(0xFF0F1C2E) : null,
        foregroundColor: isFloodMobile ? Colors.white : null,
        systemOverlayStyle: isFloodMobile ? SystemUiOverlayStyle.light : null,
        titleTextStyle: isFloodMobile
            ? MobileSpec.title.copyWith(color: Colors.white)
            : null,
        title: const Text('Ảnh bài viết'),
        actions: [
          IconButton(
            tooltip: 'Đặt lại thu phóng',
            onPressed: () => transformation.value = Matrix4.identity(),
            icon: const Icon(AppIcons.refresh),
          ),
        ],
      ),
      body: AppContentWidth(
        child: Column(
          children: [
            Expanded(
              child: model.error != null
                  ? Center(
                      child: DataState(
                        title: 'Chưa tải được ảnh',
                        message: model.error!.message,
                        action: model.refresh,
                      ),
                    )
                  : model.bytes == null
                  ? Center(
                      child: CircularProgressIndicator(
                        color: isFloodMobile ? const Color(0xFF94A3B8) : null,
                      ),
                    )
                  : InteractiveViewer(
                      key: const ValueKey('post-image-zoom'),
                      transformationController: transformation,
                      minScale: 1,
                      maxScale: 5,
                      child: Center(
                        child: Image.memory(
                          model.bytes!,
                          fit: BoxFit.contain,
                          cacheWidth: 2048,
                          semanticLabel: 'Ảnh do tác giả đính kèm',
                          errorBuilder: (_, error, stack) => DataState(
                            title: 'Ảnh không hợp lệ',
                            message: 'Vui lòng thử tải lại ảnh.',
                            action: model.refresh,
                          ),
                        ),
                      ),
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Dùng hai ngón tay để thu phóng ảnh.',
                  style: isFloodMobile
                      ? MobileSpec.metadata.copyWith(
                          color: const Color(0xFFD6E0EA),
                        )
                      : AppTypography.secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
