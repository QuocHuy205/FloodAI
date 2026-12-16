import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';
import '../view_models/areas_view_model.dart';
import '../view_models/followed_areas_view_model.dart';
import 'widgets/followed_area_tile.dart';

class MobileAreaDirectory extends StatefulWidget {
  const MobileAreaDirectory({
    super.key,
    required this.model,
    required this.repository,
    required this.onSignIn,
    required this.onAdd,
    required this.onExplore,
    required this.onOpen,
    required this.onRemove,
    this.initialArea,
    this.onLocate,
    this.onOpenWeather,
  });

  final FollowedAreasViewModel model;
  final AreasRepository repository;
  final VoidCallback onSignIn, onAdd, onExplore;
  final ValueChanged<Area> onOpen, onRemove;
  final ValueChanged<Area>? onOpenWeather;
  final Area? Function()? initialArea;
  final Future<Area?> Function()? onLocate;

  @override
  State<MobileAreaDirectory> createState() => _MobileAreaDirectoryState();
}

class _MobileAreaDirectoryState extends State<MobileAreaDirectory> {
  late final _directory = AreasViewModel(widget.repository);
  final _query = TextEditingController();
  bool _started = false;
  bool _locating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && TickerMode.of(context)) {
      _started = true;
      _directory.search('');
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _directory.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final locate = widget.onLocate;
    if (locate == null || _locating) return;
    setState(() => _locating = true);
    final area = await locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (area != null && TickerMode.of(context)) widget.onOpen(area);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _directory,
    builder: (context, _) {
      final model = widget.model;
      final theme = Theme.of(context).textTheme;
      final current = widget.initialArea?.call();
      final available = _directory.areas
          .where((area) => !model.followedIds.contains(area.id))
          .toList(growable: false);
      final ready = !model.mutating && !model.loading;
      final searching = _directory.query.isNotEmpty;
      final preview = searching ? available : available.take(6).toList();
      final saved = model.rows.where(
        (row) =>
            !searching ||
            row.follow.area.name.toLowerCase().contains(
              _directory.query.toLowerCase(),
            ) ||
            _directory.areas.any((area) => area.id == row.follow.area.id),
      );
      return SafeArea(
        bottom: false,
        child: AppContentWidth(
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([model.refresh(), _directory.retry()]);
            },
            child: CustomScrollView(
              key: const ValueKey('followed-areas-scroll'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    MobileSpec.margin,
                    18,
                    MobileSpec.margin,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Khu vực',
                                style: theme.headlineMedium,
                              ),
                            ),
                            if (widget.onLocate != null)
                              TextButton.icon(
                                onPressed: _locating ? null : _locate,
                                style: TextButton.styleFrom(
                                  backgroundColor: MobileColors.surface,
                                ),
                                icon: const Icon(Icons.my_location, size: 19),
                                label: Text(_locating ? 'Đang tìm…' : 'Vị trí'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _query,
                          onChanged: _directory.changeQuery,
                          textInputAction: TextInputAction.search,
                          onSubmitted: _directory.search,
                          decoration: InputDecoration(
                            hintText: 'Tìm khu vực',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Xóa từ khóa tìm kiếm',
                                    onPressed: () {
                                      _query.clear();
                                      _directory.search('');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (model.session.restoring)
                          const SkeletonBlock(height: 84)
                        else if (!model.signedIn)
                          Material(
                            color: MobileSpec.secondarySurface,
                            borderRadius: BorderRadius.circular(
                              MobileSpec.fieldRadius,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                              child: Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.bookmark_outline_rounded,
                                        color: MobileColors.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Đăng nhập để lưu khu vực',
                                          style: theme.titleSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: widget.onSignIn,
                                    child: const Text('Đăng nhập'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Đang theo dõi (${model.rows.length})',
                                style: theme.titleSmall,
                              ),
                              TextButton(
                                key: const ValueKey('add-followed-area'),
                                onPressed: ready ? widget.onAdd : null,
                                child: const Text('Thêm khu vực'),
                              ),
                            ],
                          ),
                          if (model.mutationError case final error?)
                            InlineNotice(message: error),
                          if (model.error case final error?)
                            InlineNotice(
                              message: error.message,
                              action: model.mutating ? null : model.refresh,
                            ),
                          if (model.loading && model.rows.isEmpty)
                            const SkeletonBlock(height: 96)
                          else if (model.rows.isEmpty && model.error == null)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text('Bạn chưa theo dõi khu vực nào'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (model.signedIn)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MobileSpec.margin,
                    ),
                    sliver: SliverList.list(
                      children: [
                        for (final row in saved)
                          Padding(
                            key: ValueKey(row.follow.area.id),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: FollowedAreaTile(
                              row: row,
                              current: current?.id == row.follow.area.id,
                              mutating: model.mutating,
                              onOpen: () => widget.onOpen(row.follow.area),
                              onWeather: widget.onOpenWeather == null
                                  ? null
                                  : () =>
                                        widget.onOpenWeather!(row.follow.area),
                              onRetry: () => model.retryWeather(row),
                              onRemove: () => widget.onRemove(row.follow.area),
                            ),
                          ),
                      ],
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    MobileSpec.margin,
                    12,
                    MobileSpec.margin,
                    4,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          searching ? 'Kết quả phù hợp' : 'Khám phá',
                          style: theme.titleSmall,
                        ),
                        if (!searching)
                          TextButton(
                            onPressed: widget.onExplore,
                            child: const Text('Khám phá khu vực'),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_directory.busy ||
                    _directory.error != null ||
                    preview.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: _directory.busy
                          ? const SkeletonBlock(height: 104)
                          : _directory.error != null
                          ? InlineNotice(
                              message: _directory.error!.message,
                              action: _directory.retry,
                            )
                          : Text(
                              searching
                                  ? 'Không tìm thấy khu vực phù hợp.'
                                  : 'Danh mục chưa có khu vực khác.',
                              style: theme.bodySmall,
                            ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.builder(
                      itemCount: preview.length,
                      itemBuilder: (context, index) {
                        final area = preview[index];
                        final follow = model.signedIn
                            ? TextButton(
                                onPressed: ready
                                    ? () async {
                                        if (await model.follow(area.id) &&
                                            mounted) {
                                          await HapticFeedback.selectionClick();
                                        }
                                      }
                                    : null,
                                child: const Text('Theo dõi'),
                              )
                            : null;
                        final stackAction =
                            follow != null &&
                            MediaQuery.textScalerOf(context).scale(14) > 20;
                        return Padding(
                          key: ValueKey(area.id),
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Material(
                            color: MobileColors.surface,
                            child: Column(
                              children: [
                                const Divider(),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                    color: MobileColors.primary,
                                  ),
                                  title: Text(area.name),
                                  onTap: () => widget.onOpen(area),
                                  trailing: stackAction
                                      ? null
                                      : follow ??
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                            ),
                                ),
                                if (stackAction)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        0,
                                        12,
                                        8,
                                      ),
                                      child: follow,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SliverBottomInset(spacing: 20),
              ],
            ),
          ),
        ),
      );
    },
  );
}
