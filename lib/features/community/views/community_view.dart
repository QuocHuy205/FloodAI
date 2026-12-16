import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/navigation/leave_guard.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/community.dart';
import '../view_models/community_view_model.dart';
import '../repositories/community_repository.dart';
import 'post_details_view.dart';
import 'post_image_view.dart';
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
    final dialog = kIsWeb
        ? showFluidDialog<bool>
        : isFloodMobile
        ? showMobileReport
        : showDialog<bool>;
    final sent = await dialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: isFloodMobile,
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

  Widget _webPageHeader(BuildContext context, {required bool showAside}) =>
      FluidPageHeader(
        title: 'Cộng đồng',
        actions: [
          FluidPickerButton(
            key: const ValueKey('community-area'),
            onPressed: () => chooseArea(context),
            icon: Icons.location_on_outlined,
            label: model.areaName ?? 'Chọn khu vực',
          ),
          if (!showAside && session.user != null && onMine != null)
            TextButton(
              onPressed: onMine,
              child: const Text('Bài viết của tôi'),
            ),
          FilledButton.icon(
            key: const ValueKey('community-compose'),
            onPressed: session.restoring
                ? null
                : session.user == null
                ? onSignIn
                : onCompose,
            icon: const Icon(Icons.add_rounded, size: 19),
            label: const Text('Đăng bài'),
          ),
        ],
      );

  Widget _webFeedHeader(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final type in <PostType?>[null, ...PostType.values])
            FluidChoiceChip(
              key: ValueKey('community-type-${type?.value ?? 'ALL'}'),
              label: type?.label ?? 'Tất cả',
              selected: model.type == type,
              onSelected: (_) => model.filter(type),
            ),
        ],
      ),
      if (model.posts.isEmpty || model.error != null || model.busy) ...[
        const SizedBox(height: 14),
        _status(context),
      ],
    ],
  );

  Widget _webAside(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FluidSurface(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: FluidColors.soft,
                  foregroundColor: FluidColors.primary,
                  child: Icon(Icons.location_on_outlined, size: 20),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Khu vực đang xem',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        model.areaName ?? 'Chưa chọn',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (session.user != null && onMine != null)
              TextButton.icon(
                onPressed: onMine,
                icon: const Icon(Icons.article_outlined, size: 17),
                label: const Text('Bài viết của tôi'),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      FluidSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: FluidColors.hydrology,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Về thông tin cộng đồng',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Bài viết được duyệt trước khi công khai. Thông tin do cộng đồng chia sẻ và chưa được xác minh khoa học.',
              style: TextStyle(color: FluidColors.secondary, height: 1.5),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _status(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (model.areaId == null)
        AppSurface(
          child: DataState(
            title: 'Chọn khu vực để xem cộng đồng',
            message: 'Xem thông tin công khai mà không cần đăng nhập.',
            icon: AppIcons.locationOnOutlined,
            action: () => chooseArea(context),
            actionLabel: 'Chọn khu vực',
          ),
        ),
      if (!kIsWeb && !isFloodMobile && model.areaName != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('Khu vực: ${model.areaName}', style: AppTypography.label),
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
            action: isFloodMobile ? null : model.refresh,
          ),
        ),
    ],
  );

  Widget _posts() => SliverList.separated(
    itemCount: model.posts.length,
    separatorBuilder: (_, _) =>
        isFloodMobile ? const Divider() : const SizedBox(height: 12),
    itemBuilder: (context, index) {
      final post = model.posts[index];
      return CommunityPostCard(
        post: post,
        repository: repository,
        feed: true,
        areaLabel: post.areaId == model.areaId
            ? model.areaName
            : 'Trong phạm vi khu vực đã chọn',
        onReport: () => report(context, post.id),
        onPhoto: isFloodMobile && post.media.isNotEmpty
            ? () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => PostImageView(
                    postId: post.id,
                    mediaId: post.media.first.id,
                    repository: repository,
                  ),
                ),
              )
            : null,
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
  );

  Widget _pagination() => Column(
    children: [
      if (model.loadingMore) const CircularProgressIndicator(),
      if (model.pageError != null)
        InlineNotice(
          message: 'Chưa tải được trang tiếp theo. ${model.pageError!.message}',
          action: model.loadingMore ? null : model.next,
        )
      else if (model.hasNextPage)
        OutlinedButton(
          onPressed: model.busy || model.loadingMore ? null : model.next,
          child: const Text('Tải thêm'),
        ),
      if (!kIsWeb && !isFloodMobile && model.posts.isNotEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Text(
            'Nội dung đã được duyệt; chưa xác minh khoa học.',
            style: AppTypography.secondary,
          ),
        ),
    ],
  );

  List<Widget> _webSlivers(BuildContext context) {
    final showAside =
        MediaQuery.sizeOf(context).width >= 940 &&
        MediaQuery.textScalerOf(context).scale(16) <= 24;
    final feed = SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _webFeedHeader(context)),
        if (model.posts.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.only(top: 16),
            sliver: _posts(),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _pagination(),
          ),
        ),
      ],
    );
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 30, bottom: 24),
          child: _webPageHeader(context, showAside: showAside),
        ),
      ),
      SliverCrossAxisGroup(
        slivers: [
          SliverCrossAxisExpanded(flex: 7, sliver: feed),
          if (showAside) ...[
            const SliverConstrainedCrossAxis(
              maxExtent: 20,
              sliver: SliverToBoxAdapter(child: SizedBox.shrink()),
            ),
            SliverCrossAxisExpanded(
              flex: 3,
              sliver: SliverToBoxAdapter(child: _webAside(context)),
            ),
          ],
        ],
      ),
      if (!showAside)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text(
              'Bài viết cộng đồng được duyệt trước khi công khai và chưa được xác minh khoa học.',
              style: TextStyle(color: FluidColors.secondary),
            ),
          ),
        ),
      const SliverToBoxAdapter(child: FluidFooter()),
    ];
  }

  List<Widget> _nativeSlivers(BuildContext context) => [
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
      padding: EdgeInsets.fromLTRB(
        isFloodMobile ? MobileSpec.margin : 16,
        isFloodMobile ? 0 : 24,
        isFloodMobile ? MobileSpec.margin : 16,
        0,
      ),
      sliver: SliverToBoxAdapter(child: _status(context)),
    ),
    SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: isFloodMobile ? MobileSpec.margin : 16,
      ),
      sliver: _posts(),
    ),
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: _pagination(),
      ),
    ),
  ];

  Widget _mobileComposeButton(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(
      end: MobileSpec.margin,
      top: 4,
      bottom: MediaQuery.paddingOf(context).bottom + 8,
    ),
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FloatingActionButton.extended(
        key: const ValueKey('community-compose'),
        heroTag: null,
        backgroundColor: MobileColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: MobileSpec.controlShape,
        onPressed: session.restoring
            ? null
            : session.user == null
            ? onSignIn
            : onCompose,
        icon: const Icon(Icons.edit_square, size: 21),
        label: const Text('Đăng bài'),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, session]),
    builder: (context, _) {
      final body = SafeArea(
        bottom: false,
        child: AppContentWidth(
          webMaxWidth: FluidLayout.maxWidth,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: kIsWeb
                  ? FluidLayout.gutter(MediaQuery.sizeOf(context).width)
                  : 0,
            ),
            child: RefreshIndicator(
              onRefresh: model.refresh,
              child: CustomScrollView(
                key: ValueKey(
                  'community-scroll-${model.areaId}${isFloodMobile ? '' : '-${model.type?.value}'}',
                ),
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  ...kIsWeb ? _webSlivers(context) : _nativeSlivers(context),
                  if (!isFloodMobile) const SliverBottomInset(),
                ],
              ),
            ),
          ),
        ),
      );
      return Scaffold(
        body: isFloodMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: body),
                  _mobileComposeButton(context),
                ],
              )
            : body,
      );
    },
  );
}
