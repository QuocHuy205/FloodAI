import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/flow.dart';
import '../view_models/flow_view_models.dart';
import 'flow_detail_view.dart';
import 'widgets/flow_follow_button.dart';
import 'widgets/flow_forecast_content.dart';
import 'widgets/flow_panels.dart';

class FlowWebWorkspace extends StatefulWidget {
  const FlowWebWorkspace({
    super.key,
    required this.model,
    required this.follows,
    required this.areas,
    required this.onSignIn,
    this.savedOnly,
  });

  final FlowCatalogViewModel model;
  final FlowFollowsViewModel follows;
  final AreasRepository areas;
  final VoidCallback onSignIn;
  final ValueNotifier<bool>? savedOnly;

  @override
  State<FlowWebWorkspace> createState() => _FlowWebWorkspaceState();
}

class _FlowWebWorkspaceState extends State<FlowWebWorkspace> {
  late final _search = TextEditingController(text: widget.model.query);
  FlowForecastViewModel? _forecast;
  String? _forecastArea;
  bool _desktop = false;
  bool _onlyFollowed = false;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_syncSelection);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final desktop =
        MediaQuery.sizeOf(context).width >= 1000 && FluidLayout.wide(context);
    if (desktop && !_desktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncSelection());
    }
    _desktop = desktop;
  }

  @override
  void didUpdateWidget(covariant FlowWebWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model == widget.model) return;
    oldWidget.model.removeListener(_syncSelection);
    widget.model.addListener(_syncSelection);
    _forecast?.dispose();
    _forecast = null;
    _forecastArea = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSelection());
  }

  @override
  void dispose() {
    widget.model.removeListener(_syncSelection);
    _forecast?.dispose();
    _search.dispose();
    super.dispose();
  }

  void _syncSelection() {
    if (!mounted || !_desktop) return;
    final vm = widget.model;
    if (!vm.initialized || vm.busy || vm.error != null) return;
    final selected = vm.locations
        .where((location) => location.code == _forecast?.location.code)
        .firstOrNull;
    final next =
        selected ??
        vm.locations.where((location) => location.supported).firstOrNull ??
        vm.locations.firstOrNull;
    _selectForecast(next);
  }

  void _selectForecast(FlowLocation? location) {
    final scope = widget.model.area?.code;
    final previous = _forecast;
    if (location?.code == previous?.location.code &&
        location?.supported == previous?.location.supported) {
      _forecastArea = scope;
      return;
    }
    final next = location == null
        ? null
        : FlowForecastViewModel(widget.model.repository, location);
    setState(() {
      _forecast = next;
      _forecastArea = scope;
    });
    previous?.dispose();
    if (next != null) unawaited(next.refresh());
  }

  FlowBasin? _basinFor(FlowLocation? location) => widget.model.basins
      .where((basin) => basin.code == location?.basinCode)
      .firstOrNull;

  void _openStation(FlowLocation location) {
    FocusScope.of(context).unfocus();
    if (_desktop) {
      _selectForecast(location);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FlowDetailView(
          location: location,
          basinName: _basinFor(location)?.name,
          basins: widget.model.basins,
          locations: widget.model.locations,
          repository: widget.model.repository,
          follows: widget.follows,
          onSignIn: widget.onSignIn,
        ),
      ),
    );
  }

  Future<void> _chooseArea() async {
    final selected = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(repository: widget.areas, picker: true),
      ),
    );
    if (!mounted ||
        selected == null ||
        selected.code == widget.model.area?.code) {
      return;
    }
    await widget.model.selectArea(selected);
  }

  Future<void> _chooseBasin() async {
    final model = widget.model;
    final basin = await showFluidChoices<FlowBasin>(
      context: context,
      title: 'Chọn lưu vực',
      icon: Icons.water_outlined,
      options: model.basins,
      label: (basin) => basin.name,
      isSelected: (basin) => basin.code == _forecast?.location.basinCode,
    );
    if (!mounted || basin == null || model.busy) return;
    model.selectBasin(basin.code);
    final locations = model.locations.where(
      (location) => location.basinCode == basin.code,
    );
    final current = locations
        .where((location) => location.code == _forecast?.location.code)
        .firstOrNull;
    _selectForecast(
      current ??
          locations.where((location) => location.supported).firstOrNull ??
          locations.firstOrNull,
    );
  }

  Future<void> _chooseStation(FlowBasin basin) async {
    final model = widget.model;
    final location = await showFluidChoices<FlowLocation>(
      context: context,
      title: 'Chọn điểm dự báo',
      icon: Icons.location_on_outlined,
      options: model.locations
          .where((location) => location.basinCode == basin.code)
          .toList(growable: false),
      label: (location) => location.name,
      isSelected: (location) => location.code == _forecast?.location.code,
    );
    if (mounted && location != null && !model.busy) _selectForecast(location);
  }

  void _toggleSaved(bool selected) {
    if (!widget.follows.signedIn) {
      widget.onSignIn();
    } else if (widget.savedOnly case final savedOnly?) {
      savedOnly.value = selected;
    } else {
      setState(() => _onlyFollowed = selected);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.model,
      widget.follows,
      widget.savedOnly,
    ]),
    builder: (context, _) {
      final vm = widget.model;
      final forecast = _forecastArea == vm.area?.code ? _forecast : null;
      final basin = _basinFor(forecast?.location);
      final active = (_desktop && forecast != null)
          ? forecast.location.code
          : null;
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: FluidContent(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.wait([vm.initialize(), widget.follows.refresh()]);
              },
              child: ListView(
                key: const PageStorageKey('web-flow-catalog'),
                padding: const EdgeInsets.fromLTRB(
                  0,
                  24,
                  0,
                  32,
                ).withBottomInsetOf(context),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Container(
                    padding: EdgeInsets.all(_desktop ? 28 : 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      image: const DecorationImage(
                        image: AssetImage('assets/auth/lake-hero.webp'),
                        fit: BoxFit.cover,
                        alignment: Alignment(0, .32),
                        colorFilter: ColorFilter.mode(
                          Color(0xc4062b38),
                          BlendMode.srcOver,
                        ),
                      ),
                    ),
                    child: Theme(
                      data: buildFluidWebTheme(dark: true),
                      child: FluidPageHeader(
                        title: 'Sông ngòi',
                        caption: 'Dự báo lưu lượng theo ngày · GMT',
                        actions: [
                          if (_desktop && vm.basins.isNotEmpty)
                            FluidPickerButton(
                              label: basin?.name ?? 'Chọn lưu vực',
                              icon: Icons.water_outlined,
                              onPressed: vm.busy ? null : _chooseBasin,
                            ),
                          if (_desktop && basin != null && forecast != null)
                            FluidPickerButton(
                              label: forecast.location.name,
                              icon: Icons.location_on_outlined,
                              onPressed: vm.busy
                                  ? null
                                  : () => _chooseStation(basin),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_desktop && (vm.error == null || forecast != null))
                    LayoutBuilder(
                      builder: (context, size) => Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: (size.maxWidth * .22).clamp(248.0, 286.0),
                            child: _catalog(active),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _ForecastPane(
                              forecast: forecast,
                              basin: basin,
                              loading: vm.busy,
                              follows: widget.follows,
                              onSignIn: widget.onSignIn,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _catalog(active),
                  if (!_desktop) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Dữ liệu mô hình tham khảo, không phải cảnh báo lũ chính thức.',
                      style: TextStyle(color: context.sky.onSurfaceVariant),
                    ),
                  ],
                  const FluidFooter(),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _catalog(String? active) {
    final vm = widget.model, follows = widget.follows;
    final filterSaved =
        (widget.savedOnly?.value ?? _onlyFollowed) && follows.signedIn;
    final groups = <(FlowBasin, List<FlowLocation>)>[
      for (final basin in vm.visibleBasins)
        (
          basin,
          vm
              .matching(basin)
              .where(
                (location) =>
                    !filterSaved ||
                    follows.contains('BASIN', basin.code) ||
                    follows.contains('FORECAST_LOCATION', location.code),
              )
              .toList(growable: false),
        ),
    ].where((group) => group.$2.isNotEmpty).toList(growable: false);
    return FluidSurface(
      padding: EdgeInsets.all(_desktop ? 16 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FluidSectionTitle("Điểm dự báo"),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: vm.search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Tìm điểm, lưu vực',
              labelStyle: TextStyle(fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FluidPickerButton(
                label: vm.area?.name ?? 'Tất cả khu vực',
                icon: Icons.location_on_outlined,
                onPressed: _chooseArea,
              ),
              FluidChoiceChip(
                label: 'Đang theo dõi',
                selected: filterSaved,
                onSelected: _toggleSaved,
              ),
              if (vm.area != null)
                TextButton(
                  onPressed: () => vm.selectArea(null),
                  child: const Text('Bỏ lọc khu vực'),
                ),
            ],
          ),
          if (vm.basins.isNotEmpty)
            ExpansionTile(
              key: const PageStorageKey('web-flow-basins'),
              tilePadding: EdgeInsets.zero,
              title: Text(
                vm.basins
                        .where((b) => b.code == vm.basinCode)
                        .firstOrNull
                        ?.name ??
                    "Lọc lưu vực",
              ),
              children: [
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FluidChoiceChip(
                      label: 'Tất cả lưu vực',
                      selected: vm.basinCode == null,
                      onSelected: (_) => vm.selectBasin(null),
                    ),
                    for (final basin in vm.basins)
                      FluidChoiceChip(
                        label: basin.name,
                        selected: vm.basinCode == basin.code,
                        onSelected: (_) => vm.selectBasin(basin.code),
                      ),
                  ],
                ),
              ],
            ),
          if (vm.mappingStatus != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '${flowStatus(vm.mappingStatus!)}. Liên kết địa lý không phải tín hiệu ngập của khu vực.',
                style: TextStyle(
                  color: context.sky.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          if (vm.busy || (filterSaved && follows.busy))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (vm.error case final error?)
            DataState(
              title: 'Chưa tải được danh mục',
              message: flowError(error),
              action: vm.busy ? null : vm.initialize,
            ),
          if (follows.error case final error?)
            InlineNotice(
              message: flowError(error),
              action: follows.busy ? null : follows.refresh,
            ),
          if (vm.initialized &&
              !vm.busy &&
              vm.error == null &&
              groups.isEmpty &&
              (!filterSaved || (follows.loaded && !follows.busy)))
            DataState(
              title: filterSaved
                  ? 'Chưa có điểm theo dõi phù hợp'
                  : 'Chưa có điểm phù hợp',
              message: vm.mappingStatus == 'UNMAPPED'
                  ? 'Khu vực này chưa được liên kết lưu vực.'
                  : 'Thử từ khóa, khu vực hoặc lưu vực khác.',
            ),
          for (final (basin, locations) in groups) ...[
            const SizedBox(height: 20),
            Text(
              basin.name,
              style: TextStyle(
                color: context.sky.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (basin.description.isNotEmpty &&
                searchFlow(basin.description) !=
                    searchFlow('Lưu vực ${basin.name}'))
              Padding(
                padding: const EdgeInsets.only(top: 3, bottom: 4),
                child: Text(
                  basin.description,
                  style: TextStyle(
                    color: context.sky.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            if (follows.signedIn)
              Align(
                alignment: Alignment.centerLeft,
                child: FlowFollowButton(
                  model: follows,
                  type: 'BASIN',
                  code: basin.code,
                  onSignIn: widget.onSignIn,
                ),
              ),
            const SizedBox(height: 5),
            for (final location in locations)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _StationRow(
                  location: location,
                  selected: location.code == active,
                  onPressed: () => _openStation(location),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.location,
    required this.selected,
    required this.onPressed,
  });

  final FlowLocation location;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: OutlinedButton(
      key: ValueKey('web-flow-station-${location.code}'),
      onPressed: onPressed,
      style:
          OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            backgroundColor: selected
                ? context.sky.primaryContainer
                : context.glass,
            foregroundColor: selected
                ? context.sky.primary
                : context.sky.onSurface,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: context.sky.primary, width: 1.5)
                  : selected
                  ? BorderSide(color: context.line)
                  : BorderSide.none,
            ),
          ),
      child: Row(
        children: [
          Expanded(child: Text(location.name)),
          const SizedBox(width: 8),
          if (location.supported)
            Icon(
              selected ? Icons.check_rounded : Icons.chevron_right_rounded,
              size: 17,
            )
          else
            Flexible(
              child: Text(
                'Chưa hỗ trợ',
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: context.sky.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _ForecastPane extends StatelessWidget {
  const _ForecastPane({
    required this.forecast,
    required this.basin,
    required this.loading,
    required this.follows,
    required this.onSignIn,
  });

  final FlowForecastViewModel? forecast;
  final FlowBasin? basin;
  final bool loading;
  final FlowFollowsViewModel follows;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final model = forecast;
    if (model == null) {
      return loading
          ? const FlowLoading()
          : const FluidSurface(
              child: DataState(
                title: 'Chọn điểm dự báo',
                message: 'Chọn một điểm trong danh mục để xem lưu lượng.',
              ),
            );
    }
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final data = model.data;
        if (data == null && model.busy) return const FlowLoading();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!model.location.supported || model.error?.statusCode == 422)
              FluidSurface(
                child: Column(
                  children: [
                    const DataState(
                      title: 'Điểm này chưa hỗ trợ dự báo',
                      message: 'Bạn có thể xem dự báo tại một điểm khác.',
                    ),
                    FlowFollowButton(
                      model: follows,
                      type: 'FORECAST_LOCATION',
                      code: model.location.code,
                      onSignIn: onSignIn,
                    ),
                  ],
                ),
              ),
            if (model.error case final error? when error.statusCode != 422)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InlineNotice(
                  message: flowError(error),
                  action: model.busy ? null : model.refresh,
                ),
              ),
            if (data != null)
              FlowForecastContent(
                key: ValueKey(model.location.code),
                data: data,
                basinName: basin?.name,
                onRefresh: model.busy ? null : model.refresh,
                followControl: FlowFollowButton(
                  model: follows,
                  type: 'FORECAST_LOCATION',
                  code: model.location.code,
                  onSignIn: onSignIn,
                ),
              ),
          ],
        );
      },
    );
  }
}
