import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/mobile_sheet.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/flow.dart';
import '../view_models/flow_view_models.dart';
import 'widgets/flow_follow_button.dart';
import 'widgets/flow_mobile_forecast.dart';

class FlowMobileWorkspace extends StatefulWidget {
  const FlowMobileWorkspace({
    super.key,
    required this.catalog,
    required this.follows,
    required this.areas,
    required this.onSignIn,
    this.savedOnly,
  });

  final FlowCatalogViewModel catalog;
  final FlowFollowsViewModel follows;
  final AreasRepository areas;
  final VoidCallback onSignIn;
  final ValueNotifier<bool>? savedOnly;

  @override
  State<FlowMobileWorkspace> createState() => _FlowMobileWorkspaceState();
}

class _FlowMobileWorkspaceState extends State<FlowMobileWorkspace> {
  final _savedFilter = ValueNotifier(false);
  FlowForecastViewModel? _forecast;
  FlowForecast? _lastSnapshot;
  List<FlowBasin> _basins = [];
  List<FlowLocation> _locations = [];
  bool _catalogOpen = false;
  bool _choosing = false;

  @override
  void initState() {
    super.initState();
    widget.catalog.addListener(_catalogChanged);
    widget.savedOnly?.addListener(_savedRequested);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _catalogChanged();
      _savedRequested();
    });
  }

  @override
  void dispose() {
    widget.catalog.removeListener(_catalogChanged);
    widget.savedOnly?.removeListener(_savedRequested);
    _savedFilter.dispose();
    _forecast?.removeListener(_forecastChanged);
    _forecast?.dispose();
    super.dispose();
  }

  void _catalogChanged() {
    final catalog = widget.catalog;
    if (catalog.takeWidgetPoint() case final point?) {
      if (catalog.area == null && !catalog.busy && catalog.error == null) {
        _basins = catalog.basins;
        _locations = catalog.locations;
      }
      _select(
        _locations.where((p) => p.code == point.code).firstOrNull ?? point,
      );
      return;
    }
    if (!catalog.initialized || catalog.busy || catalog.error != null) return;
    if (catalog.area == null) {
      _basins = catalog.basins;
      _locations = catalog.locations;
    }
    if (_forecast case final forecast?) {
      if (catalog.area != null) return;
      final available = _locations
          .where((point) => point.code == forecast.location.code)
          .firstOrNull;
      if (available != null) {
        _select(available);
        return;
      }
    }
    _select(_locations.where((point) => point.supported).firstOrNull);
  }

  void _forecastChanged() {
    if (_forecast?.data case final data?) {
      if (!identical(data, _lastSnapshot)) {
        widget.catalog.onForecast?.call(data);
      }
      _lastSnapshot = data;
    }
  }

  void _select(FlowLocation? point) {
    final previous = _forecast;
    if (point?.code == previous?.location.code &&
        point?.basinCode == previous?.location.basinCode &&
        point?.supported == previous?.location.supported) {
      return;
    }
    previous?.removeListener(_forecastChanged);
    final next = point == null
        ? null
        : FlowForecastViewModel(widget.catalog.repository, point);
    setState(() {
      _forecast = next;
      _lastSnapshot = null;
    });
    previous?.dispose();
    if (next != null) {
      next.addListener(_forecastChanged);
      unawaited(next.refresh());
    }
  }

  void _savedRequested() {
    final request = widget.savedOnly;
    if (request == null || !request.value) return;
    request.value = false;
    if (!widget.follows.signedIn) return;
    _savedFilter.value = true;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (mounted && widget.follows.signedIn) unawaited(_openCatalog());
    });
    binding.ensureVisualUpdate();
  }

  Future<void> _openCatalog() async {
    if (_catalogOpen) return;
    _catalogOpen = true;
    try {
      final result = await Navigator.of(context).push<FlowLocation>(
        MaterialPageRoute(
          builder: (_) => _MobileFlowCatalog(
            model: widget.catalog,
            follows: widget.follows,
            areas: widget.areas,
            onSignIn: widget.onSignIn,
            savedFilter: _savedFilter,
            selectedCode: _forecast?.location.code,
          ),
        ),
      );
      if (mounted && result != null) _select(result);
    } finally {
      _catalogOpen = false;
    }
  }

  List<FlowBasin> get _availableBasins =>
      _basins.isEmpty ? widget.catalog.basins : _basins;
  List<FlowLocation> get _availablePoints =>
      _locations.isEmpty ? widget.catalog.locations : _locations;

  FlowBasin? _basin(String? code) =>
      _availableBasins.where((basin) => basin.code == code).firstOrNull;

  Future<void> _pickPoint() async {
    if (_choosing) return;
    _choosing = true;
    try {
      var code =
          _forecast?.location.basinCode ?? _availableBasins.firstOrNull?.code;
      final pointsHeading = GlobalKey();
      final point = await showMobileSheet<FlowLocation>(
        context,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) {
            final points = _availablePoints.where(
              (item) => item.basinCode == code,
            );
            return MobileSheetContent(
              title: const Text('Chọn lưu vực và điểm dự báo'),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Lưu vực', style: MobileSpec.metadata),
                  for (final basin in _availableBasins) ...[
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(basin.name),
                      selected: code == basin.code,
                      trailing: Icon(
                        code == basin.code
                            ? Icons.check_rounded
                            : Icons.chevron_right_rounded,
                      ),
                      onTap: () {
                        setSheetState(() => code = basin.code);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (pointsHeading.currentContext case final target?) {
                            Scrollable.ensureVisible(
                              target,
                              duration: MobileMotion.reduced(target)
                                  ? Duration.zero
                                  : MobileMotion.tab,
                            );
                          }
                        });
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Điểm dự báo',
                    key: pointsHeading,
                    style: MobileSpec.metadata,
                  ),
                  if (points.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Chưa có điểm dự báo phù hợp.'),
                    ),
                  for (final item in points) ...[
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      subtitle: Text(_locationStatus(item)),
                      selected: _forecast?.location.code == item.code,
                      trailing: Icon(
                        _forecast?.location.code == item.code
                            ? Icons.check_rounded
                            : Icons.chevron_right_rounded,
                      ),
                      onTap: () => Navigator.of(sheetContext).pop(item),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
      if (mounted && point != null) _select(point);
    } finally {
      _choosing = false;
    }
  }

  Future<void> _refresh() {
    if (_forecast case final forecast?) return forecast.refresh();
    return widget.catalog.initialize();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.catalog, _forecast]),
    builder: (context, _) {
      final catalog = widget.catalog;
      final model = _forecast;
      final point = model?.location;
      final basin = _basin(point?.basinCode);
      final disabled = _availableBasins.isEmpty;
      final busy = model?.busy ?? catalog.busy;
      // An explicit unsupported response supersedes any cached forecast.
      // Temporary failures keep the last result from this exact point.
      final data = point?.supported == true && model?.error?.statusCode != 422
          ? model?.data ?? _lastSnapshot
          : null;
      final catalogText =
          MediaQuery.sizeOf(context).width >= 350 &&
          MediaQuery.textScalerOf(context).scale(14) <= 19;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Sông ngòi'),
          actions: [
            if (catalogText)
              TextButton.icon(
                key: const ValueKey('mobile-flow-catalog'),
                onPressed: _openCatalog,
                icon: const Icon(Icons.tune_rounded, size: 19),
                label: const Text('Danh mục'),
              )
            else
              IconButton(
                key: const ValueKey('mobile-flow-catalog'),
                tooltip: 'Danh mục sông ngòi',
                onPressed: _openCatalog,
                icon: const Icon(Icons.tune_rounded),
              ),
            IconButton(
              tooltip: 'Làm mới dự báo',
              onPressed: busy ? null : _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            key: const PageStorageKey('mobile-flow-forecast'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              MobileSpec.margin,
              6,
              MobileSpec.margin,
              20,
            ).withBottomInsetOf(context),
            children: [
              if (!disabled || point != null) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _ForecastSelector(
                      value: basin?.name ?? 'Chọn lưu vực',
                      hint: 'Chọn lưu vực',
                      onPressed: disabled ? null : _pickPoint,
                    ),
                    _ForecastSelector(
                      value: point?.name ?? 'Chọn điểm dự báo',
                      hint: 'Chọn điểm dự báo',
                      selected: point != null,
                      onPressed: disabled ? null : _pickPoint,
                    ),
                    if (point != null)
                      FlowFollowButton(
                        model: widget.follows,
                        type: 'FORECAST_LOCATION',
                        code: point.code,
                        onSignIn: widget.onSignIn,
                        iconOnly: true,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (busy && data == null)
                const _MobileForecastSkeleton()
              else if (point == null)
                MobileFlowPanel(
                  padding: EdgeInsets.zero,
                  child: DataState(
                    title: catalog.error == null
                        ? 'Chọn điểm dự báo'
                        : 'Chưa tải được danh mục',
                    message: catalog.error == null
                        ? 'Mở danh mục để chọn một điểm và xem dự báo lưu lượng.'
                        : flowError(catalog.error!),
                    action: catalog.error == null ? _openCatalog : _refresh,
                    actionLabel: catalog.error == null
                        ? 'Mở danh mục'
                        : 'Thử lại',
                    icon: Icons.water_outlined,
                  ),
                )
              else if (!point.supported || model?.error?.statusCode == 422)
                MobileFlowPanel(
                  padding: EdgeInsets.zero,
                  child: DataState(
                    title: 'Điểm này chưa hỗ trợ dự báo',
                    message: '${point.name} · ${_locationStatus(point)}',
                    icon: Icons.info_outline_rounded,
                    action: disabled ? _openCatalog : _pickPoint,
                    actionLabel: 'Chọn điểm khác',
                  ),
                )
              else if (data != null)
                MobileFlowForecast(
                  key: ValueKey(point.code),
                  data: data,
                  refreshFailed: model?.error == null
                      ? null
                      : '${flowError(model!.error!)} Đang hiển thị dự báo gần nhất của điểm này.',
                  onRefresh: busy ? null : _refresh,
                )
              else if (model?.error case final error?)
                MobileFlowPanel(
                  padding: EdgeInsets.zero,
                  child: DataState(
                    title: error.statusCode == 503
                        ? 'Tạm thời chưa lấy được dự báo'
                        : 'Chưa lấy được dự báo',
                    message: flowError(error),
                    icon: Icons.cloud_off_outlined,
                    action: _refresh,
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _MobileForecastSkeleton extends StatelessWidget {
  const _MobileForecastSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải dự báo',
    liveRegion: true,
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBlock(height: 18, width: 148),
        SizedBox(height: 12),
        SkeletonBlock(height: 42, width: 155),
        SizedBox(height: 8),
        SkeletonBlock(height: 14, width: 180),
        SizedBox(height: 22),
        SkeletonBlock(height: 218, width: double.infinity),
        SizedBox(height: 12),
        SkeletonBlock(height: 38, width: double.infinity),
        SizedBox(height: 18),
        SkeletonBlock(height: 18, width: 208),
      ],
    ),
  );
}

class _ForecastSelector extends StatelessWidget {
  const _ForecastSelector({
    required this.value,
    required this.hint,
    required this.onPressed,
    this.selected = false,
  });

  final String value, hint;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: hint,
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: MobileSpec.secondarySurface,
        foregroundColor: selected ? MobileSpec.selectedText : MobileSpec.ink,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        side: const BorderSide(color: MobileSpec.divider),
        shape: MobileSpec.controlShape,
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hint == 'Chọn lưu vực' ? 'Lưu vực' : 'Điểm dự báo',
                  style: MobileSpec.metadata,
                ),
                Text(value),
              ],
            ),
          ),
          const SizedBox(width: 5),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
        ],
      ),
    ),
  );
}

String _locationStatus(FlowLocation point) => point.supported
    ? 'Hỗ trợ dự báo'
    : switch (point.status) {
        'DRAFT' || 'PROBING' || 'PENDING_VERIFICATION' =>
          '${flowStatus(point.status)} · Chưa có dự báo',
        _ => 'Chưa hỗ trợ dự báo',
      };

class _MobileFlowCatalog extends StatefulWidget {
  const _MobileFlowCatalog({
    required this.model,
    required this.follows,
    required this.areas,
    required this.onSignIn,
    required this.savedFilter,
    required this.selectedCode,
  });

  final FlowCatalogViewModel model;
  final FlowFollowsViewModel follows;
  final AreasRepository areas;
  final VoidCallback onSignIn;
  final ValueNotifier<bool> savedFilter;
  final String? selectedCode;

  @override
  State<_MobileFlowCatalog> createState() => _MobileFlowCatalogState();
}

class _MobileFlowCatalogState extends State<_MobileFlowCatalog> {
  late final _search = TextEditingController(text: widget.model.query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([widget.model.initialize(), widget.follows.refresh()]);
  }

  Future<void> _filters() async {
    FocusScope.of(context).unfocus();
    final model = widget.model;
    final selected = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: MobileMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => FractionallySizedBox(
        heightFactor: .76,
        child: ListenableBuilder(
          listenable: Listenable.merge([model, widget.savedFilter]),
          builder: (context, _) => SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              children: [
                Text(
                  'Bộ lọc sông ngòi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(model.area?.name ?? 'Tất cả khu vực'),
                  subtitle: const Text('Phạm vi địa lý'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(context, 'area'),
                ),
                if (model.area != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: model.busy
                          ? null
                          : () => model.selectArea(null),
                      child: const Text('Bỏ lọc khu vực'),
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Đang theo dõi'),
                  value: widget.savedFilter.value && widget.follows.signedIn,
                  onChanged: (value) {
                    if (widget.follows.signedIn) {
                      widget.savedFilter.value = value;
                    } else {
                      Navigator.pop(context, 'sign-in');
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tất cả lưu vực'),
                  selected: model.basinCode == null,
                  trailing: model.basinCode == null
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => model.selectBasin(null),
                ),
                for (final basin in model.basins)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(basin.name),
                    selected: model.basinCode == basin.code,
                    trailing: model.basinCode == basin.code
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => model.selectBasin(basin.code),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (selected == 'sign-in') {
      widget.onSignIn();
    } else if (selected == 'area') {
      final area = await Navigator.of(context).push<Area>(
        MaterialPageRoute(
          builder: (_) => AreasView(repository: widget.areas, picker: true),
        ),
      );
      if (mounted && area != null && area.code != model.area?.code) {
        await model.selectArea(area);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: ValueListenableBuilder<bool>(
        valueListenable: widget.savedFilter,
        builder: (context, saved, _) =>
            Text(saved ? 'Điểm dự báo đã lưu' : 'Danh mục sông ngòi'),
      ),
      actions: [
        IconButton(
          tooltip: 'Bộ lọc',
          onPressed: _filters,
          icon: const Icon(Icons.filter_list_rounded),
        ),
        const SizedBox(width: 6),
      ],
    ),
    body: ListenableBuilder(
      listenable: Listenable.merge([
        widget.model,
        widget.follows,
        widget.savedFilter,
      ]),
      builder: (context, _) {
        final model = widget.model;
        final follows = widget.follows;
        final filtered = widget.savedFilter.value && follows.signedIn;
        final groups = <(FlowBasin, List<FlowLocation>)>[
          for (final basin in model.visibleBasins)
            (
              basin,
              model
                  .matching(basin)
                  .where(
                    (point) =>
                        !filtered ||
                        follows.contains('BASIN', basin.code) ||
                        follows.contains('FORECAST_LOCATION', point.code),
                  )
                  .toList(growable: false),
            ),
        ].where((group) => group.$2.isNotEmpty).toList(growable: false);
        return RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _search,
                        onChanged: model.search,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Tìm điểm dự báo hoặc lưu vực',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: model.query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Xóa tìm kiếm',
                                  onPressed: () {
                                    _search.clear();
                                    model.search('');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                      ),
                      if (filtered ||
                          model.area != null ||
                          model.basinCode != null)
                        Wrap(
                          spacing: 8,
                          children: [
                            if (filtered)
                              InputChip(
                                label: const Text('Đang theo dõi'),
                                onDeleted: () =>
                                    widget.savedFilter.value = false,
                              ),
                            if (model.area case final area?)
                              InputChip(
                                label: Text(area.name),
                                onDeleted: model.busy
                                    ? null
                                    : () => model.selectArea(null),
                              ),
                            if (model.basinCode case final code?)
                              InputChip(
                                label: Text(
                                  model.basins
                                          .where((b) => b.code == code)
                                          .firstOrNull
                                          ?.name ??
                                      'Lưu vực đã chọn',
                                ),
                                onDeleted: () => model.selectBasin(null),
                              ),
                          ],
                        ),
                      if (model.busy || (filtered && follows.busy)) ...[
                        const SizedBox(height: 16),
                        const SkeletonBlock(height: 100),
                      ],
                      if (model.error case final error?)
                        DataState(
                          title: 'Chưa tải được danh mục',
                          message: flowError(error),
                          action: model.busy ? null : model.initialize,
                        ),
                      if (follows.error case final error?)
                        InlineNotice(
                          message: flowError(error),
                          action: follows.busy ? null : follows.refresh,
                        ),
                      if (groups.isEmpty &&
                          !model.busy &&
                          model.error == null &&
                          (!filtered || (follows.loaded && !follows.busy)))
                        DataState(
                          title: filtered
                              ? 'Chưa có điểm theo dõi phù hợp'
                              : 'Chưa có điểm phù hợp',
                          message: model.mappingStatus == 'UNMAPPED'
                              ? 'Khu vực này chưa được liên kết lưu vực.'
                              : 'Thử từ khóa, khu vực hoặc lưu vực khác.',
                          icon: Icons.water_outlined,
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  20,
                ).withBottomInsetOf(context),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final (basin, points) = groups[index];
                    final followed = follows.contains('BASIN', basin.code);
                    final description = basin.description.trim();
                    final showDescription =
                        description.isNotEmpty &&
                        searchFlow(description) !=
                            searchFlow('Lưu vực ${basin.name}');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  basin.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              FlowFollowButton(
                                model: follows,
                                type: 'BASIN',
                                code: basin.code,
                                onSignIn: widget.onSignIn,
                                iconOnly: true,
                              ),
                            ],
                          ),
                          if (showDescription || followed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  if (followed)
                                    const Text(
                                      'Đang theo dõi',
                                      style: TextStyle(
                                        color: MobileColors.primary,
                                      ),
                                    ),
                                  if (showDescription)
                                    Text(
                                      description,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          MobileFlowPanel(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (
                                  var index = 0;
                                  index < points.length;
                                  index++
                                ) ...[
                                  if (index != 0)
                                    const Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                    ),
                                  ListTile(
                                    key: ValueKey(
                                      'mobile-flow-point-${points[index].code}',
                                    ),
                                    title: Text(points[index].name),
                                    subtitle: Text(
                                      _locationStatus(points[index]),
                                    ),
                                    selected:
                                        points[index].code ==
                                        widget.selectedCode,
                                    trailing: Icon(
                                      follows.contains(
                                            'FORECAST_LOCATION',
                                            points[index].code,
                                          )
                                          ? Icons.bookmark_outline_rounded
                                          : Icons.chevron_right_rounded,
                                    ),
                                    onTap: () =>
                                        Navigator.pop(context, points[index]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
