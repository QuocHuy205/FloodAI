import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../weather/repositories/weather_repository.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';
import '../view_models/followed_areas_view_model.dart';
import 'areas_view.dart';
import 'fluid_area_discovery.dart';
import 'mobile_area_directory.dart';
import 'widgets/followed_area_tile.dart';

class FollowedAreasView extends StatelessWidget {
  const FollowedAreasView({
    super.key,
    required this.model,
    required this.repository,
    this.weatherRepository,
    this.initialArea,
    this.onLocate,
    required this.onSignIn,
    required this.onOpenArea,
    this.onOpenWeather,
  });
  final FollowedAreasViewModel model;
  final AreasRepository repository;
  final WeatherRepository? weatherRepository;
  final Area? Function()? initialArea;
  final Future<Area?> Function()? onLocate;
  final VoidCallback onSignIn;
  final ValueChanged<Area> onOpenArea;
  final ValueChanged<Area>? onOpenWeather;

  void _notice(BuildContext context, String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          duration: const Duration(seconds: 6),
        ),
      );
  }

  Future<void> _add(BuildContext context) async {
    final area = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(
          repository: repository,
          picker: true,
          saveMode: true,
          followedAreaIds: model.followedIds,
        ),
      ),
    );
    if (area == null || !context.mounted || !model.signedIn) return;
    final saved = await model.follow(area.id);
    if (!context.mounted) return;
    if (saved) {
      _notice(context, 'Đã theo dõi ${area.name}');
      if (isFloodMobile) await HapticFeedback.selectionClick();
    }
  }

  Future<void> _remove(BuildContext context, int id, String name) async {
    final undo = model.undoFor(id);
    if (!await model.unfollow(id) || !context.mounted) return;
    _notice(
      context,
      'Đã bỏ theo dõi $name',
      action: SnackBarAction(
        label: 'Hoàn tác',
        onPressed: () async {
          final restored = await undo();
          if (context.mounted && restored) {
            _notice(context, 'Đã theo dõi lại $name');
          }
        },
      ),
    );
  }

  Widget _savedAreas(BuildContext context) {
    final tiles = [
      for (final row in model.rows)
        FollowedAreaTile(
          key: ValueKey(row.follow.area.id),
          row: row,
          mutating: model.mutating,
          onOpen: () => onOpenArea(row.follow.area),
          onRetry: () => model.retryWeather(row),
          onRemove: () =>
              _remove(context, row.follow.area.id, row.follow.area.name),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (kIsWeb &&
            constraints.maxWidth >= 720 &&
            MediaQuery.textScalerOf(context).scale(16) <= 24) {
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final tile in tiles)
                SizedBox(
                  width: (constraints.maxWidth - 16) / 2,
                  child: AppSurface(
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: tile,
                    ),
                  ),
                ),
            ],
          );
        }
        return AppSurface(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                for (final (index, tile) in tiles.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  tile,
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, model.session]),
    builder: (context, _) => Scaffold(
      backgroundColor: kIsWeb ? Colors.transparent : null,
      body: kIsWeb && weatherRepository != null
          ? FluidAreaDiscovery(
              areas: repository,
              weather: weatherRepository!,
              followed: model,
              onSignIn: onSignIn,
              onOpenArea: onOpenArea,
              onAdd: () => _add(context),
              onRemove: (area) => _remove(context, area.id, area.name),
              onOpenWeather: onOpenWeather ?? onOpenArea,
              initialArea: initialArea,
              onLocate: onLocate,
            )
          : isFloodMobile
          ? MobileAreaDirectory(
              model: model,
              repository: repository,
              initialArea: initialArea,
              onLocate: onLocate,
              onSignIn: onSignIn,
              onAdd: () => _add(context),
              onOpen: onOpenArea,
              onOpenWeather: onOpenWeather,
              onRemove: (area) => _remove(context, area.id, area.name),
              onExplore: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AreasView(repository: repository, onOpenArea: onOpenArea),
                ),
              ),
            )
          : SafeArea(
              bottom: false,
              child: AppContentWidth(
                webMaxWidth: 1320,
                child: RefreshIndicator(
                  onRefresh: model.refresh,
                  child: ListView(
                    key: const ValueKey('followed-areas-scroll'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      24,
                      16,
                      32,
                    ).withBottomInsetOf(context),
                    children: [
                      if (kIsWeb)
                        FluidPageHeader(
                          title: 'Khu vực theo dõi',
                          caption:
                              'Truy cập nhanh những địa phương bạn quan tâm.',
                          actions: [
                            FilledButton.icon(
                              key: const ValueKey('add-followed-area'),
                              onPressed:
                                  model.session.restoring || model.mutating
                                  ? null
                                  : () => _add(context),
                              icon: const Icon(AppIcons.addLocation),
                              label: const Text('Thêm khu vực'),
                            ),
                          ],
                        )
                      else ...[
                        Text(
                          'Khu vực theo dõi',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Thời tiết và thông tin tại những nơi bạn quan tâm',
                          style: AppTypography.body,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const ValueKey('add-followed-area'),
                          onPressed: model.session.restoring || model.mutating
                              ? null
                              : model.signedIn
                              ? () => _add(context)
                              : onSignIn,
                          icon: const Icon(AppIcons.addLocation),
                          label: const Text('Thêm khu vực'),
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (model.session.restoring)
                        const LinearProgressIndicator()
                      else if (!model.signedIn) ...[
                        AppSurface(
                          child: DataState(
                            title: 'Đăng nhập để lưu khu vực',
                            message:
                                'Lưu những nơi bạn quan tâm để truy cập nhanh trên các thiết bị.',
                            icon: AppIcons.bookmarksOutlined,
                            action: onSignIn,
                            actionLabel: 'Đăng nhập',
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AreasView(
                                repository: repository,
                                onOpenArea: onOpenArea,
                              ),
                            ),
                          ),
                          child: const Text('Khám phá khu vực'),
                        ),
                      ] else ...[
                        if (model.mutating || model.loading) ...[
                          const LinearProgressIndicator(minHeight: 2),
                          const SizedBox(height: 12),
                        ],
                        if (model.mutationError != null) ...[
                          InlineNotice(message: model.mutationError!),
                          const SizedBox(height: 12),
                        ],
                        if (model.error != null) ...[
                          InlineNotice(
                            message:
                                'Chưa tải lại được danh sách. ${model.error!.message}',
                            action: model.mutating ? null : model.refresh,
                          ),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          'Đã lưu (${model.rows.length})',
                          style: AppTypography.label,
                        ),
                        const SizedBox(height: 12),
                        if (model.loading && model.rows.isEmpty)
                          const SkeletonBlock(height: 104)
                        else if (model.rows.isEmpty && model.error == null)
                          AppSurface(
                            child: DataState(
                              title: 'Bạn chưa theo dõi khu vực nào',
                              message:
                                  'Chọn Thêm khu vực để lưu nơi bạn quan tâm.',
                              icon: AppIcons.bookmarksOutlined,
                            ),
                          )
                        else if (model.rows.isNotEmpty)
                          _savedAreas(context),
                        const SizedBox(height: 16),
                        const Text(
                          'Việc lưu khu vực giúp truy cập nhanh và không tự động bật thông báo đẩy.',
                          style: AppTypography.secondary,
                        ),
                      ],
                      if (kIsWeb) const FluidFooter(),
                    ],
                  ),
                ),
              ),
            ),
    ),
  );
}
