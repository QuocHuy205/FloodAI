import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../weather/models/weather.dart';
import '../../weather/presentation/weather_condition.dart';
import '../../weather/presentation/weather_format.dart';
import '../../weather/repositories/weather_repository.dart';
import '../../weather/views/widgets/fluid_weather_icon.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';
import '../view_models/areas_view_model.dart';
import '../view_models/followed_areas_view_model.dart';
import 'widgets/followed_area_tile.dart';

class FluidAreaDiscovery extends StatefulWidget {
  const FluidAreaDiscovery({
    super.key,
    required this.areas,
    required this.weather,
    required this.followed,
    required this.onSignIn,
    required this.onOpenArea,
    required this.onAdd,
    required this.onRemove,
    this.buildPreview,
    this.initialArea,
    this.onLocate,
  });

  final AreasRepository areas;
  final WeatherRepository weather;
  final FollowedAreasViewModel followed;
  final VoidCallback onSignIn, onAdd;
  final ValueChanged<Area> onOpenArea, onRemove;
  final Widget Function(Area)? buildPreview;
  final Area? Function()? initialArea;
  final Future<Area?> Function()? onLocate;

  @override
  State<FluidAreaDiscovery> createState() => _FluidAreaDiscoveryState();
}

class _FluidAreaDiscoveryState extends State<FluidAreaDiscovery> {
  late final _directory = AreasViewModel(widget.areas);
  final _query = TextEditingController();
  final _currents = <int, Future<CurrentWeather?>>{};
  Area? _selected, _defaultArea;
  bool _started = false, _locating = false;
  int _limit = 6;

  @override
  void initState() {
    super.initState();
    _directory.addListener(_rememberDefault);
  }

  void _rememberDefault() {
    if (_defaultArea == null && _directory.query.isEmpty) {
      _defaultArea = _ordered.firstOrNull;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && TickerMode.of(context)) {
      _started = true;
      _directory.search('', weatherOnly: true);
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _directory.dispose();
    super.dispose();
  }

  Future<CurrentWeather?> _current(int id) async {
    try {
      return await widget.weather.current(id);
    } on ApiException {
      return null;
    } on FormatException {
      return null;
    }
  }

  List<Area> get _ordered {
    final areas = _directory.areas;
    if (_directory.query.isNotEmpty) return areas;
    const featured = [
      'da_nang',
      'ca_mau',
      'hue',
      'ha_noi',
      'ho_chi_minh',
      'can_tho',
    ];
    return {
      for (final code in featured)
        for (final area in areas.where((area) => area.code == code))
          area.id: area,
      for (final area in areas.where((area) => area.level == 'PROVINCE'))
        area.id: area,
      for (final area in areas) area.id: area,
    }.values.toList();
  }

  void _choose(Area area, bool split) {
    if (split) {
      setState(() => _selected = area);
    } else {
      widget.onOpenArea(area);
    }
  }

  Future<void> _locate(bool split) async {
    setState(() => _locating = true);
    try {
      final area = await widget.onLocate!();
      if (mounted && area != null) _choose(area, split);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _search(String value) {
    setState(() => _limit = 6);
    _directory.changeQuery(value, weatherOnly: true);
  }

  Widget _grid(List<Widget> tiles) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 12.0;
      final two =
          constraints.maxWidth >= 490 &&
          MediaQuery.textScalerOf(context).scale(16) <= 22;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final tile in tiles)
            SizedBox(
              width: two
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth,
              child: tile,
            ),
        ],
      );
    },
  );

  Widget _saved(bool split, Area? active) {
    final model = widget.followed;
    if (model.session.restoring) return const SkeletonBlock(height: 88);
    if (!model.signedIn) {
      return FluidSurface(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              color: FluidColors.primary,
            ),
            const Text('Đăng nhập để lưu khu vực quan tâm.'),
            TextButton(
              onPressed: widget.onSignIn,
              child: const Text('Đăng nhập'),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FluidSectionTitle('Đang theo dõi'),
        const SizedBox(height: 12),
        if (model.mutating || model.loading)
          const LinearProgressIndicator(minHeight: 2),
        if (model.mutationError case final message?)
          InlineNotice(message: message),
        if (model.error case final error?)
          InlineNotice(
            message: error.message,
            action: model.mutating ? null : model.refresh,
          ),
        if (model.rows.isEmpty && !model.loading && model.error == null)
          const FluidSurface(
            padding: EdgeInsets.all(16),
            child: Text('Bạn chưa theo dõi khu vực nào.'),
          ),
        _grid([
          for (final row in model.rows)
            _AreaTileSurface(
              key: ValueKey('saved-${row.follow.area.id}'),
              selected: split && active?.id == row.follow.area.id,
              child: FollowedAreaTile(
                row: row,
                mutating: model.mutating,
                onOpen: () => _choose(row.follow.area, split),
                onRetry: () => model.retryWeather(row),
                onRemove: () => widget.onRemove(row.follow.area),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _discover(List<Area> places, bool split, Area? active) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          const FluidSectionTitle('Khám phá khu vực'),
          if (widget.onLocate != null)
            OutlinedButton.icon(
              onPressed: _locating ? null : () => _locate(split),
              icon: const Icon(Icons.my_location_rounded, size: 17),
              label: Text(_locating ? 'Đang xác định…' : 'Vị trí hiện tại'),
            ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        key: const ValueKey('web-area-search'),
        controller: _query,
        onChanged: _search,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: 'Tìm tỉnh, thành phố',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _query.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xóa tìm kiếm',
                  onPressed: () {
                    _query.clear();
                    _search('');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
        ),
      ),
      const SizedBox(height: 12),
      if (_directory.error case final error?)
        InlineNotice(message: error.message, action: _directory.retry)
      else if (!_started || _directory.busy)
        const SkeletonBlock(height: 92)
      else if (places.isEmpty)
        const FluidSurface(
          padding: EdgeInsets.all(16),
          child: Text('Không tìm thấy khu vực phù hợp.'),
        )
      else ...[
        _grid([
          for (final area in places.take(_limit))
            _DiscoveryTile(
              key: ValueKey('discover-${area.id}'),
              area: area,
              selected: split && active?.id == area.id,
              current: _currents.putIfAbsent(area.id, () => _current(area.id)),
              onOpen: () => _choose(area, split),
            ),
        ]),
        if (places.length > _limit)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _limit += 6),
              child: const Text('Xem thêm khu vực'),
            ),
          ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => FluidContent(
    child: ListenableBuilder(
      listenable: _directory,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final split =
              widget.buildPreview != null &&
              constraints.maxWidth >= 910 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22;
          final places = _ordered;
          final model = widget.followed;
          final active =
              _selected ??
              widget.initialArea?.call() ??
              model.rows.firstOrNull?.follow.area ??
              _defaultArea;
          final directory = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _saved(split, active),
              const SizedBox(height: 22),
              _discover(places, split, active),
            ],
          );
          return ListView(
            key: const PageStorageKey('fluid-area-workspace'),
            padding: const EdgeInsets.only(
              top: 22,
              bottom: 16,
            ).withBottomInsetOf(context),
            children: [
              FluidPageHeader(
                title: 'Khu vực',
                actions: [
                  if (model.signedIn)
                    Chip(label: Text('${model.rows.length} đang theo dõi')),
                  FilledButton.icon(
                    key: const ValueKey('add-followed-area'),
                    onPressed: model.session.restoring || model.mutating
                        ? null
                        : model.signedIn
                        ? widget.onAdd
                        : widget.onSignIn,
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Thêm khu vực'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (split)
                AppResponsiveColumns(
                  breakpoint: 910,
                  mainFlex: 3,
                  asideFlex: 2,
                  main: directory,
                  aside: AnimatedSwitcher(
                    duration: FluidLayout.reducedMotion(context)
                        ? Duration.zero
                        : FluidLayout.pageMotion,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        for (final child in previous)
                          ExcludeFocus(
                            child: ExcludeSemantics(
                              child: IgnorePointer(child: child),
                            ),
                          ),
                        if (current != null) current,
                      ],
                    ),
                    child: active == null
                        ? const SkeletonBlock(height: 250)
                        : KeyedSubtree(
                            key: ValueKey(active.id),
                            child: widget.buildPreview!(active),
                          ),
                  ),
                )
              else
                directory,
              const FluidFooter(),
            ],
          );
        },
      ),
    ),
  );
}

class _AreaTileSurface extends StatelessWidget {
  const _AreaTileSurface({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: AnimatedContainer(
      duration: FluidLayout.reducedMotion(context)
          ? Duration.zero
          : FluidLayout.controlMotion,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: selected ? FluidColors.primary : FluidColors.border,
        ),
      ),
      padding: const EdgeInsets.all(1),
      child: Material(
        color: FluidColors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    ),
  );
}

class _DiscoveryTile extends StatelessWidget {
  const _DiscoveryTile({
    super.key,
    required this.area,
    required this.selected,
    required this.current,
    required this.onOpen,
  });

  final Area area;
  final bool selected;
  final Future<CurrentWeather?> current;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => _AreaTileSurface(
    selected: selected,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        child: FutureBuilder<CurrentWeather?>(
          future: current,
          builder: (context, snapshot) {
            final data = snapshot.data;
            return Row(
              children: [
                FluidWeatherIcon(
                  code: data?.code,
                  isDay: data?.isDay,
                  size: 23,
                  color: FluidColors.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        data != null
                            ? WeatherCondition.label(data.code)
                            : snapshot.connectionState ==
                                  ConnectionState.waiting
                            ? 'Đang tải thời tiết…'
                            : 'Chưa có dữ liệu',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (data?.temperature case final temperature?)
                  Text(
                    WeatherFormat.temperature(temperature),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: FluidColors.icon,
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
