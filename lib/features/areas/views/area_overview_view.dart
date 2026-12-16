import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../community/repositories/community_repository.dart';
import '../../community/views/widgets/community_post_card.dart';
import '../../weather/models/weather.dart';
import '../../weather/presentation/weather_condition.dart';
import '../../weather/presentation/weather_format.dart';
import '../../weather/presentation/weather_media.dart';
import '../../weather/presentation/weather_period.dart';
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
    this.onCompose,
    this.embedded = false,
  });
  final Area area;
  final WeatherRepository weather;
  final CommunityRepository community;
  final FollowedAreasViewModel followed;
  final VoidCallback onSignIn;
  final VoidCallback? onCompose;
  final ValueChanged<Area> onWeather, onCommunity;
  final ValueChanged<int> onPost;
  final bool embedded;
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

  Widget _embedded(BuildContext context, Widget follow) {
    final data = model.weather.data;
    final period = weatherPeriod(
      validAt: data?.validAt,
      timeZone: data?.timeZone,
      isDay: data?.isDay,
    );
    final poster = WeatherMedia.forSky(
      weatherScene(
        data?.code,
        data?.isDay,
        validAt: data?.validAt,
        timeZone: data?.timeZone,
      ),
      period,
    ).poster;
    final stats = [
      ('Độ ẩm', WeatherFormat.number(data?.humidity, unit: '%')),
      (
        'Gió',
        WeatherFormat.number(data?.windSpeed, unit: ' km/h', decimals: 1),
      ),
      (
        'Mưa',
        WeatherFormat.number(data?.precipitation, unit: ' mm', decimals: 1),
      ),
    ];
    return FluidSurface(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    poster,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x380B1727), Color(0xDB0B1727)],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 44, 20, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.area.name,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              model.weather.loading && data == null
                                  ? 'Đang tải thời tiết…'
                                  : WeatherCondition.label(data?.code),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      if (data != null)
                        Text(
                          WeatherFormat.temperature(data.temperature),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(color: Colors.white),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (data != null)
                        Text(
                          '${data.source} · ${WeatherFormat.timestamp(data.validAt, data.timeZone)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      follow,
                    ],
                  ),
                  if (model.weather.error case final error?)
                    InlineNotice(
                      message: error.message,
                      action: model.weather.loading ? null : model.loadWeather,
                    ),
                  if (data?.isStale == true)
                    const InlineNotice(
                      message: 'Đang hiển thị dữ liệu thời tiết đã lưu.',
                    ),
                  if (data != null) ...[
                    const SizedBox(height: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: FluidColors.hover,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 22,
                          runSpacing: 8,
                          children: [
                            for (final (label, value) in stats)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  Text(
                                    value,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => widget.onWeather(widget.area),
                        icon: const Icon(Icons.wb_cloudy_outlined, size: 18),
                        label: const Text('Xem dự báo thời tiết'),
                      ),
                    ),
                  ],
                  const Divider(),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const FluidSectionTitle('Cộng đồng tại khu vực'),
                      TextButton(
                        onPressed: () => widget.onCommunity(widget.area),
                        child: const Text('Xem bảng tin'),
                      ),
                    ],
                  ),
                  if (model.posts.loading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (model.posts.error case final error?)
                    InlineNotice(
                      message: error.message,
                      action: model.posts.loading ? null : model.loadPosts,
                    ),
                  if (model.posts.data?.isEmpty == true)
                    Text(
                      'Chưa có bài viết công khai.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  for (final post in model.posts.data ?? [])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        post.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${postTypeLabel(post.type)} · ${communityTime(post.observedAt)}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => widget.onPost(post.id),
                    ),
                ],
              ),
            ),
          ],
        ),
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
            backgroundColor: isFloodMobile
                ? saved
                      ? MobileColors.primary
                      : MobileColors.soft
                : saved
                ? AppColors.primaryContainer
                : null,
            foregroundColor: isFloodMobile && saved ? Colors.white : null,
          ),
          onPressed:
              follows.session.restoring || follows.loading || follows.mutating
              ? null
              : toggleFollow,
          icon: Icon(
            saved
                ? (kIsWeb ? Icons.bookmark_rounded : AppIcons.bookmarksOutlined)
                : (kIsWeb ? Icons.bookmark_add_outlined : AppIcons.addLocation),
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
      if (widget.embedded) return _embedded(context, followControl);
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: AppContentWidth(
            webMaxWidth: FluidLayout.maxWidth,
            child: RefreshIndicator(
              onRefresh: model.refresh,
              child: ListView(
                key: ValueKey('area-overview-${widget.area.id}'),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (kIsWeb)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        FluidLayout.gutter(MediaQuery.sizeOf(context).width),
                        20,
                        FluidLayout.gutter(MediaQuery.sizeOf(context).width),
                        8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextButton.icon(
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Khu vực'),
                          ),
                          const SizedBox(height: 10),
                          FluidPageHeader(
                            title: widget.area.name,
                            caption:
                                'Thời tiết và thông tin cộng đồng tại địa phương.',
                            actions: [followControl],
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      color: isFloodMobile ? Colors.white : AppColors.surface,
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
                    padding: EdgeInsets.fromLTRB(
                      kIsWeb
                          ? FluidLayout.gutter(MediaQuery.sizeOf(context).width)
                          : isFloodMobile
                          ? MobileSpec.margin
                          : 16,
                      16,
                      kIsWeb
                          ? FluidLayout.gutter(MediaQuery.sizeOf(context).width)
                          : isFloodMobile
                          ? MobileSpec.margin
                          : 16,
                      32,
                    ),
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
                        if (isFloodMobile)
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              const Text(
                                'Cộng đồng tại khu vực',
                                style: AppTypography.heading,
                              ),
                              TextButton(
                                onPressed: () =>
                                    widget.onCommunity(widget.area),
                                child: const Text('Xem tất cả bài viết'),
                              ),
                            ],
                          )
                        else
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
                          if (isFloodMobile)
                            Card(
                              margin: EdgeInsets.zero,
                              elevation: 0,
                              color: MobileColors.surface,
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      color: MobileColors.primary,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Chưa có bài viết công khai',
                                      style: AppTypography.label,
                                      textAlign: TextAlign.center,
                                    ),
                                    if (widget.onCompose != null)
                                      TextButton.icon(
                                        onPressed: widget.onCompose,
                                        icon: const Icon(
                                          Icons.edit_note_rounded,
                                          size: 20,
                                        ),
                                        label: const Text('Gửi ghi nhận'),
                                      ),
                                  ],
                                ),
                              ),
                            )
                          else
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
                        if (!isFloodMobile)
                          OutlinedButton(
                            onPressed: () => widget.onCommunity(widget.area),
                            child: const Text('Xem tất cả bài viết'),
                          ),
                        if (kIsWeb) const FluidFooter(),
                      ],
                    ),
                  ),
                  if (isFloodMobile)
                    SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
