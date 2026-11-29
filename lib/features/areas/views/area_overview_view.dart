import 'package:flutter/material.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../community/repositories/community_repository.dart';
import '../../community/views/widgets/community_post_card.dart';
import '../../weather/repositories/weather_repository.dart';
import '../models/area.dart';
import '../view_models/area_overview_view_model.dart';
import '../view_models/followed_areas_view_model.dart';
import 'widgets/area_weather_summary.dart';

class AreaOverviewView extends StatefulWidget {
  const AreaOverviewView({
    super.key,
    required this.area,
    required this.weather,
    required this.community,
    required this.followed,
    required this.onSignIn,
    required this.onWeather,
    required this.onCommunity,
    required this.onPost,
  });
  final Area area;
  final WeatherRepository weather;
  final CommunityRepository community;
  final FollowedAreasViewModel followed;
  final VoidCallback onSignIn;
  final ValueChanged<Area> onWeather, onCommunity;
  final ValueChanged<int> onPost;
  @override
  State<AreaOverviewView> createState() => _AreaOverviewViewState();
}

class _AreaOverviewViewState extends State<AreaOverviewView> {
  late final model = AreaOverviewViewModel(
    widget.area,
    widget.weather,
    widget.community,
  );
  @override
  void initState() {
    super.initState();
    model.refresh();
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  Future<void> toggleFollow() async {
    final follows = widget.followed;
    if (!follows.signedIn) {
      widget.onSignIn();
      return;
    }
    if (follows.error != null) {
      await follows.refresh();
      return;
    }
    final removing = follows.followedIds.contains(widget.area.id);
    final undo = follows.undoFor(widget.area.id);
    final success = removing
        ? await follows.unfollow(widget.area.id)
        : await follows.follow(widget.area.id);
    if (!mounted || !success) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            removing
                ? 'Đã bỏ theo dõi ${widget.area.name}'
                : 'Đã theo dõi ${widget.area.name}',
          ),
          action: removing
              ? SnackBarAction(
                  label: 'Hoàn tác',
                  onPressed: () async {
                    await undo();
                  },
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      model,
      widget.followed,
      widget.followed.session,
    ]),
    builder: (context, _) {
      final follows = widget.followed;
      final saved = follows.followedIds.contains(widget.area.id);
      final followControl = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 168),
        child: TextButton.icon(
          key: const ValueKey('overview-follow'),
          style: TextButton.styleFrom(
            backgroundColor: saved ? AppColors.primaryContainer : null,
          ),
          onPressed:
              follows.session.restoring || follows.loading || follows.mutating
              ? null
              : toggleFollow,
          icon: Icon(
            saved ? AppIcons.bookmarksOutlined : AppIcons.addLocation,
            size: 20,
          ),
          label: Text(
            follows.loading || follows.mutating
                ? 'Đang xử lý…'
                : follows.signedIn && follows.error != null
                ? 'Thử lại theo dõi'
                : saved
                ? 'Đang theo dõi'
                : 'Theo dõi',
          ),
        ),
      );
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: AppContentWidth(
            child: RefreshIndicator(
              onRefresh: model.refresh,
              child: ListView(
                key: ValueKey('area-overview-${widget.area.id}'),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Container(
                    color: AppColors.surface,
                    padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked =
                            constraints.maxWidth < 360 ||
                            MediaQuery.textScalerOf(context).scale(14) > 20;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                const BackButton(),
                                Expanded(
                                  child: Text(
                                    widget.area.name,
                                    style: AppTypography.heading,
                                  ),
                                ),
                                if (!stacked) ...[
                                  const SizedBox(width: 8),
                                  followControl,
                                ],
                              ],
                            ),
                            if (stacked) followControl,
                          ],
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (follows.mutationError != null) ...[
                          InlineNotice(message: follows.mutationError!),
                          const SizedBox(height: 12),
                        ],
                        if (follows.signedIn && follows.error != null) ...[
                          InlineNotice(
                            message:
                                'Chưa xác nhận được danh sách theo dõi. ${follows.error!.message}',
                            action: follows.mutating ? null : follows.refresh,
                          ),
                          const SizedBox(height: 12),
                        ],
                        AreaWeatherSummary(
                          state: model.weather,
                          onRetry: model.loadWeather,
                          onOpen: () => widget.onWeather(widget.area),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Cộng đồng tại khu vực',
                          style: AppTypography.heading,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Thông tin cộng đồng đã được duyệt nội dung; chưa xác minh khoa học.',
                          style: AppTypography.secondary,
                        ),
                        const SizedBox(height: 16),
                        if (model.posts.loading) ...[
                          const LinearProgressIndicator(minHeight: 2),
                          const SizedBox(height: 12),
                          if (model.posts.data == null)
                            const SkeletonBlock(height: 144),
                        ],
                        if (model.posts.error != null) ...[
                          InlineNotice(
                            message:
                                'Chưa tải được bài viết. ${model.posts.error!.message}',
                            action: model.posts.loading
                                ? null
                                : model.loadPosts,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (model.posts.data?.isEmpty == true &&
                            !model.posts.loading &&
                            model.posts.error == null)
                          const AppSurface(
                            child: DataState(
                              title: 'Chưa có bài viết công khai',
                              message:
                                  'Các bài viết đã được duyệt tại khu vực sẽ xuất hiện ở đây.',
                              icon: AppIcons.forumOutlined,
                            ),
                          ),
                        for (final post in model.posts.data ?? []) ...[
                          CommunityPostCard(
                            post: post,
                            repository: widget.community,
                            onOpen: () => widget.onPost(post.id),
                          ),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton(
                          onPressed: () => widget.onCommunity(widget.area),
                          child: const Text('Xem tất cả bài viết'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
