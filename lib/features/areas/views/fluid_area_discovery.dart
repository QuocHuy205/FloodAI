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
import '../../weather/views/widgets/atmospheric_scene.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';
import '../view_models/areas_view_model.dart';
import '../view_models/followed_areas_view_model.dart';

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
    required this.onOpenWeather,
    this.initialArea,
    this.onLocate,
  });

  final AreasRepository areas;
  final WeatherRepository weather;
  final FollowedAreasViewModel followed;
  final VoidCallback onSignIn, onAdd;
  final ValueChanged<Area> onOpenArea, onRemove;
  final ValueChanged<Area> onOpenWeather;
  final Area? Function()? initialArea;
  final Future<Area?> Function()? onLocate;

  @override
  State<FluidAreaDiscovery> createState() => _FluidAreaDiscoveryState();
}

class _FluidAreaDiscoveryState extends State<FluidAreaDiscovery> {
  late final _directory = AreasViewModel(widget.areas);
  final _query = TextEditingController();
  final _currents = <int, Future<CurrentWeather?>>{};
  bool _savedOnly = false;
  bool _started = false, _locating = false;
  int _limit = 6;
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

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final area = await widget.onLocate!();
      if (mounted && area != null) widget.onOpenArea(area);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _search(String value) {
    setState(() => _limit = 6);
    _directory.changeQuery(value, weatherOnly: true);
  }

  @override
  Widget build(BuildContext context) => FluidContent(
    child: ListenableBuilder(
      listenable: _directory,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final model = widget.followed;
          final saved = {for (final row in model.rows) row.follow.area.id: row};
          final only = model.signedIn && _savedOnly;
          final places = only
              ? model.rows
                    .map((row) => row.follow.area)
                    .where(
                      (area) =>
                          _query.text.isEmpty ||
                          _ordered.any((a) => a.id == area.id),
                    )
                    .toList()
              : _ordered;
          final count = box.maxWidth >= 970
              ? 3
              : box.maxWidth >= 595
              ? 2
              : 1;
          final width = (box.maxWidth - 18 * (count - 1)) / count;
          final search = TextField(
            key: const ValueKey('web-area-search'),
            controller: _query,
            onChanged: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tìm tỉnh, thành phố',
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
          );
          return ListView(
            key: const PageStorageKey('fluid-area-workspace'),
            padding: const EdgeInsets.only(
              top: 28,
              bottom: 26,
            ).withBottomInsetOf(context),
            children: [
              FluidPageHeader(
                title: 'Khu vực',
                caption: 'Thời tiết tại những nơi bạn quan tâm.',
                actions: [
                  SizedBox(width: box.maxWidth.clamp(0, 410), child: search),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả khu vực'),
                    selected: !only,
                    onSelected: (_) => setState(() => _savedOnly = false),
                  ),
                  ChoiceChip(
                    label: Text(
                      model.signedIn
                          ? 'Đã theo dõi (${saved.length})'
                          : 'Đã theo dõi',
                    ),
                    selected: only,
                    onSelected: (_) {
                      if (!model.signedIn) {
                        widget.onSignIn();
                        return;
                      }
                      setState(() {
                        _savedOnly = true;
                        _limit = 6;
                      });
                    },
                  ),
                  if (widget.onLocate != null)
                    IconButton.outlined(
                      tooltip: 'Vị trí hiện tại',
                      onPressed: _locating ? null : _locate,
                      icon: const Icon(Icons.my_location_outlined, size: 19),
                    ),
                  if (model.signedIn)
                    OutlinedButton.icon(
                      key: const ValueKey('add-followed-area'),
                      onPressed: model.mutating ? null : widget.onAdd,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm khu vực'),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (model.mutating || model.loading)
                const LinearProgressIndicator(minHeight: 2),
              if (model.mutationError case final message?)
                InlineNotice(message: message),
              if (model.error case final error?)
                InlineNotice(
                  message: error.message,
                  action: model.mutating ? null : model.refresh,
                ),
              if (_directory.error != null && (!only || _query.text.isNotEmpty))
                InlineNotice(
                  message: _directory.error!.message,
                  action: _directory.retry,
                )
              else if (!_started || _directory.busy)
                const SkeletonBlock(height: 140)
              else if (places.isEmpty)
                FluidSurface(
                  child: Text(
                    only && _query.text.isEmpty
                        ? 'Bạn chưa theo dõi khu vực nào.'
                        : 'Không tìm thấy khu vực phù hợp.',
                  ),
                )
              else ...[
                Wrap(
                  spacing: 18,
                  runSpacing: 18,
                  children: [
                    for (final area in places.take(_limit))
                      SizedBox(
                        key: ValueKey(area.id),
                        width: width,
                        child: Builder(
                          builder: (context) {
                            final row = saved[area.id];
                            Widget card(CurrentWeather? data, bool busy) =>
                                _CityCard(
                                  area: area,
                                  current: data,
                                  loading: busy,
                                  saved: row != null,
                                  onWeather: () => widget.onOpenWeather(area),
                                  onDetails: () => widget.onOpenArea(area),
                                  toggle:
                                      model.mutating || model.session.restoring
                                      ? null
                                      : () {
                                          if (!model.signedIn) {
                                            widget.onSignIn();
                                          } else if (row != null) {
                                            widget.onRemove(area);
                                          } else {
                                            model.follow(area.id);
                                          }
                                        },
                                  retry: () {
                                    if (row != null) {
                                      model.retryWeather(row);
                                    } else {
                                      setState(() => _currents.remove(area.id));
                                    }
                                  },
                                );
                            if (row != null) {
                              return card(row.weather, row.loading);
                            }
                            return FutureBuilder<CurrentWeather?>(
                              future: _currents.putIfAbsent(
                                area.id,
                                () => _current(area.id),
                              ),
                              builder: (_, v) => card(
                                v.data,
                                v.connectionState != ConnectionState.done,
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
                if (places.length > _limit)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Center(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _limit += 6),
                        child: const Text('Xem thêm khu vực'),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class _CityCard extends StatefulWidget {
  const _CityCard({
    required this.area,
    required this.current,
    required this.loading,
    required this.saved,
    required this.onWeather,
    required this.onDetails,
    required this.toggle,
    required this.retry,
  });
  final Area area;
  final CurrentWeather? current;
  final bool loading, saved;
  final VoidCallback onWeather, onDetails, retry;
  final VoidCallback? toggle;
  @override
  State<_CityCard> createState() => _CityCardState();
}

class _CityCardState extends State<_CityCard> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final data = widget.current;
    final sky = resolveWebSky(data);
    final area = widget.area;
    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: AnimatedSlide(
        offset: Offset(0, hovered ? -.014 : 0),
        duration: FluidLayout.reducedMotion(context)
            ? Duration.zero
            : FluidLayout.controlMotion,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  sky.poster,
                  cacheWidth: 740,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: Color(0xff294c61)),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [
                        Color(0xe8082031),
                        Color(0x820e2439),
                        Color(0x22091c2e),
                      ],
                    ),
                  ),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onDetails,
                  child: Padding(
                    padding: const EdgeInsets.all(21),
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  area.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 19,
                                  ),
                                ),
                              ),
                              IconButton.filled(
                                tooltip:
                                    '${widget.saved ? "Bỏ theo dõi" : "Theo dõi"} ${area.name}',
                                onPressed: widget.toggle,
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0x60071d30),
                                  foregroundColor: Colors.white,
                                ),
                                icon: Icon(
                                  widget.saved
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          if (data != null) ...[
                            Text(
                              WeatherFormat.temperature(data.temperature),
                              style: const TextStyle(
                                fontSize: 60,
                                height: 1.12,
                                letterSpacing: -2,
                                fontVariations: [FontVariation.weight(240)],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              WeatherCondition.label(data.code),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${data.isStale == true ? "Dữ liệu cũ · " : ""}${WeatherFormat.timestamp(data.validAt, data.timeZone)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ] else if (widget.loading)
                            const SizedBox(
                              height: 110,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                            )
                          else
                            TextButton.icon(
                              onPressed: widget.retry,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Tải lại thời tiết'),
                            ),
                          const SizedBox(height: 15),
                          Wrap(
                            spacing: 6,
                            children: [
                              OutlinedButton(
                                onPressed: widget.onWeather,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white30),
                                  backgroundColor: Colors.black26,
                                ),
                                child: const Text('Xem thời tiết'),
                              ),
                              IconButton(
                                tooltip: 'Chi tiết khu vực',
                                onPressed: widget.onDetails,
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
