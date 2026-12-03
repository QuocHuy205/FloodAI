import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/flow.dart';
import '../view_models/flow_view_models.dart';
import 'flow_detail_view.dart';
import 'flow_mobile_workspace.dart';
import 'flow_web_workspace.dart';
import 'widgets/flow_follow_button.dart';

class FlowCatalogView extends StatefulWidget {
  const FlowCatalogView({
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
  State<FlowCatalogView> createState() => _FlowCatalogViewState();
}

class _FlowCatalogViewState extends State<FlowCatalogView> {
  bool onlyFollowed = false;
  Future<void> selectArea() async {
    final area = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(repository: widget.areas, picker: true),
      ),
    );
    if (area != null && mounted) await widget.model.selectArea(area);
  }

  Widget _basinFilter(String label, String? code) {
    final model = widget.model;
    final selected = model.basinCode == code;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => model.selectBasin(code),
    );
  }

  @override
  Widget build(BuildContext context) => kIsWeb
      ? FlowWebWorkspace(
          model: widget.model,
          follows: widget.follows,
          areas: widget.areas,
          onSignIn: widget.onSignIn,
          savedOnly: widget.savedOnly,
        )
      : isFloodMobile
      ? FlowMobileWorkspace(
          catalog: widget.model,
          follows: widget.follows,
          areas: widget.areas,
          onSignIn: widget.onSignIn,
          savedOnly: widget.savedOnly,
        )
      : _buildNative(context);

  Widget _buildNative(BuildContext context) => ListenableBuilder(
          listenable: Listenable.merge([
            widget.model,
            widget.follows,
            widget.savedOnly,
          ]),
          builder: (context, _) {
            final vm = widget.model, follows = widget.follows;
            final filterSaved =
                (widget.savedOnly?.value ?? onlyFollowed) && follows.signedIn;
            final filtered = vm.visibleBasins
                .where(
                  (b) => vm
                      .matching(b)
                      .any(
                        (p) =>
                            !filterSaved ||
                            follows.contains('FORECAST_LOCATION', p.code) ||
                            follows.contains('BASIN', b.code),
                      ),
                )
                .toList();
            return Scaffold(
              body: SafeArea(
                bottom: false,
                child: AppContentWidth(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      await Future.wait([vm.initialize(), follows.refresh()]);
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32)
                          .withBottomInsetOf(context),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Text(
                          'Sông ngòi',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Dự báo lưu lượng GloFAS · m³/s',
                          style: AppTypography.body,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          onChanged: vm.search,
                          decoration: const InputDecoration(
                            labelText: 'Tìm điểm hoặc lưu vực',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: selectArea,
                              icon: const Icon(Icons.place_outlined),
                              label: Text(vm.area?.name ?? 'Chọn khu vực'),
                            ),
                            if (vm.area != null)
                              TextButton(
                                onPressed: () => vm.selectArea(null),
                                child: const Text('Tất cả khu vực'),
                              ),
                            FilterChip(
                              label: const Text('Đang theo dõi'),
                              selected: filterSaved,
                              onSelected: (value) {
                                if (!follows.signedIn) {
                                  widget.onSignIn();
                                  return;
                                }
                                if (widget.savedOnly case final savedOnly?) {
                                  savedOnly.value = value;
                                } else {
                                  setState(() => onlyFollowed = value);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (vm.basins.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _basinFilter('Tất cả lưu vực', null),
                              for (final basin in vm.basins)
                                _basinFilter(basin.name, basin.code),
                            ],
                          ),
                        if (vm.mappingStatus != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              '${flowStatus(vm.mappingStatus!)}. Liên kết địa lý không phải tín hiệu ngập của khu vực.',
                            ),
                          ),
                        if (vm.busy)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: LinearProgressIndicator(),
                          ),
                        if (vm.error != null)
                          DataState(
                            title: 'Chưa tải được danh mục',
                            message: flowError(vm.error!),
                            action: vm.busy ? null : vm.initialize,
                          ),
                        if (follows.error != null)
                          InlineNotice(
                            message: flowError(follows.error!),
                            action: follows.busy ? null : follows.refresh,
                          ),
                        if (onlyFollowed && follows.signedIn && follows.busy)
                          const Text('Đang tải danh sách theo dõi…'),
                        if (!vm.initialized)
                          DataState(
                            title: 'Khám phá lưu vực',
                            message:
                                'Chọn điểm để xem lượng nước những ngày tới.',
                            action: vm.initialize,
                          ),
                        if (vm.initialized &&
                            !vm.busy &&
                            vm.error == null &&
                            filtered.isEmpty &&
                            (!filterSaved || (follows.loaded && !follows.busy)))
                          DataState(
                            title: filterSaved
                                ? 'Chưa có điểm theo dõi phù hợp'
                                : 'Chưa có điểm phù hợp',
                            message: vm.mappingStatus == 'UNMAPPED'
                                ? 'Khu vực này chưa được liên kết lưu vực.'
                                : 'Thử từ khóa, khu vực hoặc lưu vực khác.',
                          ),
                        for (final basin in filtered)
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: AppSurface(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    basin.name,
                                    style: AppTypography.heading,
                                  ),
                                  Text(basin.description),
                                  FlowFollowButton(
                                    model: follows,
                                    type: 'BASIN',
                                    code: basin.code,
                                    onSignIn: widget.onSignIn,
                                  ),
                                  for (final location
                                      in vm
                                          .matching(basin)
                                          .where(
                                            (p) =>
                                                !filterSaved ||
                                                !follows.signedIn ||
                                                follows.contains(
                                                  'FORECAST_LOCATION',
                                                  p.code,
                                                ) ||
                                                follows.contains(
                                                  'BASIN',
                                                  basin.code,
                                                ),
                                          )) ...[
                                    const Divider(),
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(location.name),
                                      subtitle: Text(
                                        location.supported
                                            ? 'Xem dự báo lượng nước'
                                            : 'Chưa hỗ trợ dự báo',
                                      ),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () {
                                        FocusScope.of(context).unfocus();
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => FlowDetailView(
                                              location: location,
                                              basinName: basin.name,
                                              basins: vm.basins,
                                              locations: vm.locations,
                                              repository: vm.repository,
                                              follows: follows,
                                              onSignIn: widget.onSignIn,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        const Text(
                          'Dữ liệu mô hình tham khảo, không phải cảnh báo lũ chính thức. '
                          'Các điểm chờ xác minh chưa cung cấp dự báo.',
                          style: AppTypography.secondary,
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
