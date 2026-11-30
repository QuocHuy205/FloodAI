import 'package:flutter/material.dart';
import '../../../core/navigation/leave_guard.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../view_models/community_view_model.dart';
import '../repositories/community_repository.dart';
import 'post_details_view.dart';
import 'report_post_dialog.dart';
import 'widgets/community_post_card.dart';
import 'widgets/community_header.dart';

class CommunityView extends StatelessWidget {
  const CommunityView({
    super.key,
    required this.model,
    required this.areas,
    required this.repository,
    required this.session,
    required this.onSignIn,
    required this.onCompose,
    this.onMine,
    this.registerLeaveGuard,
  });
  final CommunityViewModel model;
  final AreasRepository areas;
  final CommunityRepository repository;
  final SessionController session;
  final VoidCallback onSignIn, onCompose;
  final VoidCallback? onMine;
  final ValueChanged<LeaveGuard?>? registerLeaveGuard;
  Future<void> chooseArea(BuildContext context) async {
    final area = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(repository: areas, picker: true),
      ),
    );
    if (context.mounted && area != null) {
      await model.select(
        area.id,
        name: area.name,
        area: area,
        initialType: model.type,
      );
    }
  }

  Future<void> report(BuildContext context, int postId) async {
    if (session.user == null) {
      onSignIn();
      return;
    }
    final owner = session.user!.id, generation = session.generation;
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: false,
      builder: (_) => ReportPostDialog(
        postId: postId,
        repository: repository,
        ownerIsCurrent: () =>
            session.user?.id == owner && session.generation == generation,
      ),
    );
    if (context.mounted && sent == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã gửi báo cáo để xem xét. Bài viết vẫn hiển thị trong lúc chờ xử lý.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, session]),
    builder: (context, _) => Scaffold(
      body: SafeArea(
        bottom: false,
        child: AppContentWidth(
          child: RefreshIndicator(
            onRefresh: model.refresh,
            child: CustomScrollView(
              key: ValueKey(
                'community-scroll-${model.areaId}-${model.type?.value}',
              ),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: CommunityHeader(
                    areaName: model.areaName,
                    type: model.type,
                    onArea: () => chooseArea(context),
                    onType: model.filter,
                    authRestoring: session.restoring,
                    onMine: session.user == null ? null : onMine,
                    onCompose: session.user == null ? onSignIn : onCompose,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (model.areaId == null)
                          AppSurface(
                            child: DataState(
                              title: 'Chọn khu vực để xem cộng đồng',
                              message:
                                  'Xem thông tin công khai mà không cần đăng nhập.',
                              icon: AppIcons.locationOnOutlined,
                              action: () => chooseArea(context),
                              actionLabel: 'Chọn khu vực',
                            ),
                          ),
                        if (model.areaName != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Khu vực: ${model.areaName}',
                              style: AppTypography.label,
                            ),
                          ),
                        if (model.busy) ...[
                          const LinearProgressIndicator(minHeight: 2),
                          const SizedBox(height: 12),
                          if (model.posts.isEmpty) ...[
                            const SkeletonBlock(height: 200),
                            const SizedBox(height: 12),
                          ],
                        ],
                        if (model.error != null) ...[
                          InlineNotice(
                            message:
                                '${model.posts.isEmpty ? 'Chưa tải được bảng tin.' : 'Chưa cập nhật được bảng tin; đang hiển thị bài đã tải trước đó.'} ${model.error!.message}',
                            action: model.busy ? null : model.refresh,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (model.areaId != null &&
                            model.posts.isEmpty &&
                            !model.busy &&
                            model.error == null)
                          AppSurface(
                            child: DataState(
                              title: model.type == null
                                  ? 'Chưa có bài viết công khai'
                                  : 'Chưa có bài viết phù hợp',
                              message: model.type == null
                                  ? 'Bài viết sẽ xuất hiện sau khi được duyệt.'
                                  : 'Thử chọn loại thông tin khác hoặc tải lại.',
                              icon: AppIcons.forumOutlined,
                              action: model.refresh,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: model.posts.length,
                    separatorBuilder: (_, i) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final post = model.posts[i];
                      return CommunityPostCard(
                        post: post,
                        repository: repository,
                        feed: true,
                        areaLabel: post.areaId == model.areaId
                            ? model.areaName
                            : 'Trong phạm vi khu vực đã chọn',
                        onReport: () => report(context, post.id),
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PostDetailsView(
                              postId: post.id,
                              repository: repository,
                              areas: areas,
                              session: session,
                              onSignIn: onSignIn,
                              registerLeaveGuard: registerLeaveGuard,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (model.loadingMore)
                          const CircularProgressIndicator(),
                        if (model.pageError != null)
                          InlineNotice(
                            message:
                                'Chưa tải được trang tiếp theo. ${model.pageError!.message}',
                            action: model.loadingMore ? null : model.next,
                          )
                        else if (model.hasNextPage)
                          OutlinedButton(
                            onPressed: model.busy || model.loadingMore
                                ? null
                                : model.next,
                            child: const Text('Tải thêm'),
                          ),
                        if (model.posts.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Text(
                              'Nội dung đã được duyệt; chưa xác minh khoa học.',
                              style: AppTypography.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SliverBottomInset(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
