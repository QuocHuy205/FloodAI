import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../models/flow.dart';
import '../repositories/flow_repository.dart';
import '../view_models/flow_view_models.dart';
import 'widgets/flow_follow_button.dart';
import 'widgets/flow_forecast_content.dart';
import 'widgets/flow_format.dart';
import 'widgets/flow_panels.dart';

class FlowDetailView extends StatefulWidget {
  const FlowDetailView({
    super.key,
    required this.location,
    this.basinName,
    this.basins = const [],
    this.locations = const [],
    required this.repository,
    required this.follows,
    required this.onSignIn,
  });
  final FlowLocation location;
  final String? basinName;
  final List<FlowBasin> basins;
  final List<FlowLocation> locations;
  final FlowRepository repository;
  final FlowFollowsViewModel follows;
  final VoidCallback onSignIn;
  @override
  State<FlowDetailView> createState() => _FlowDetailViewState();
}

class _FlowDetailViewState extends State<FlowDetailView> {
  late FlowLocation location = widget.location;
  late String? basinName = widget.basinName;
  late FlowForecastViewModel model = FlowForecastViewModel(
    widget.repository,
    location,
  );
  late List<FlowBasin> basins = widget.basins;
  late List<FlowLocation> locations = widget.locations;
  bool choosing = false, loadingChoices = false;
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

  Future<T?> sheet<T>(
    String title,
    List<T> values,
    String Function(T) name, {
    required IconData icon,
    required bool Function(T) isSelected,
  }) => kIsWeb
      ? showFluidChoices<T>(
          context: context,
          title: title,
          icon: icon,
          options: values,
          label: name,
          isSelected: isSelected,
        )
      : showModalBottomSheet<T>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .65,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: AppTypography.heading),
                    const SizedBox(height: 12),
                    if (values.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Chưa có điểm dự báo phù hợp.'),
                      ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in values)
                            ListTile(
                              title: Text(name(item)),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(context, item),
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
  Future<void> choose({bool basin = false}) async {
    if (choosing) return;
    setState(() => choosing = true);
    try {
      if (basins.isEmpty || locations.isEmpty) {
        setState(() => loadingChoices = true);
        final results = await Future.wait([
          widget.repository.basins(),
          widget.repository.locations(),
        ]);
        if (!mounted) return;
        basins = results[0].cast<FlowBasin>();
        locations = results[1].cast<FlowLocation>();
        setState(() => loadingChoices = false);
      }
      if (!mounted) return;
      var code = location.basinCode;
      if (basin) {
        final selected = await sheet(
          'Chọn lưu vực',
          basins,
          (b) => b.name,
          icon: Icons.water_outlined,
          isSelected: (b) => b.code == location.basinCode,
        );
        if (selected == null || !mounted) return;
        code = selected.code;
      }
      final selected = await sheet(
        'Chọn điểm dự báo',
        locations.where((l) => l.basinCode == code).toList(),
        (l) => l.name,
        icon: Icons.location_on_outlined,
        isSelected: (l) => l.code == location.code,
      );
      if (selected == null || !mounted) return;
      if (kIsWeb && selected.code == location.code) return;
      final names = basins.where((b) => b.code == selected.basinCode);
      model.dispose();
      setState(() {
        location = selected;
        basinName = names.isEmpty ? null : names.first.name;
        model = FlowForecastViewModel(widget.repository, selected);
      });
      model.refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(flowError(flowFailure(e)))));
      }
    } finally {
      if (mounted) {
        setState(() {
          choosing = false;
          loadingChoices = false;
        });
      }
    }
  }

  Widget selector(String label, String value, VoidCallback action) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.control)),
        side: BorderSide(color: AppColors.controlBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.control),
        onTap: choosing ? null : action,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(child: Text(value, style: AppTypography.label)),
              const Icon(Icons.keyboard_arrow_down, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Scaffold(
      appBar: kIsWeb
          ? null
          : AppBar(
              title: const Text('Sông ngòi'),
              actions: [
                IconButton(
                  tooltip: 'Làm mới dự báo',
                  onPressed: model.busy ? null : model.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: AppContentWidth(
          webMaxWidth: FluidLayout.maxWidth,
          child: RefreshIndicator(
            onRefresh: model.refresh,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                kIsWeb
                    ? FluidLayout.gutter(MediaQuery.sizeOf(context).width)
                    : 16,
                kIsWeb ? 24 : 8,
                kIsWeb
                    ? FluidLayout.gutter(MediaQuery.sizeOf(context).width)
                    : 16,
                28,
              ).withBottomInsetOf(context),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (kIsWeb) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Danh mục sông ngòi'),
                    ),
                  ),
                  FluidPageHeader(
                    title: 'Sông ngòi',
                    caption:
                        'Dự báo lưu lượng sông theo mô hình thủy văn. Nguồn cụ thể hiển thị ở từng điểm dự báo.',
                  ),
                  const SizedBox(height: 20),
                  FluidSurface(
                    child: AppResponsiveColumns(
                      breakpoint: 550,
                      mainFlex: 1,
                      main: FluidPickerButton(
                        caption: 'Lưu vực',
                        label: basinName ?? 'Chọn lưu vực',
                        icon: Icons.water_outlined,
                        onPressed: choosing ? null : () => choose(basin: true),
                      ),
                      aside: FluidPickerButton(
                        caption: 'Điểm dự báo',
                        label: location.name,
                        icon: Icons.location_on_outlined,
                        onPressed: choosing ? null : choose,
                      ),
                    ),
                  ),
                ] else ...[
                  selector(
                    'Chọn lưu vực',
                    basinName ?? 'Chọn lưu vực',
                    () => choose(basin: true),
                  ),
                  const SizedBox(height: 8),
                  selector('Chọn điểm dự báo', location.name, choose),
                ],
                if (loadingChoices) const LinearProgressIndicator(),
                if (!kIsWeb && model.data != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Cập nhật: ${flowFetched(model.data!.fetchedAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                if (!location.supported || model.error?.statusCode == 422)
                  DataState(
                    title: 'Điểm này chưa hỗ trợ dự báo',
                    message: 'Bạn có thể xem dự báo tại một điểm khác.',
                    action: () => choose(basin: true),
                    actionLabel: 'Chọn điểm khác',
                  ),
                if (model.busy && model.data == null) const FlowLoading(),
                if (model.error != null && model.error!.statusCode != 422)
                  DataState(
                    title: model.error!.statusCode == 503
                        ? 'Tạm thời chưa lấy được dự báo'
                        : 'Chưa lấy được dự báo',
                    message: model.error!.statusCode == 503
                        ? 'Nguồn dữ liệu đang gián đoạn. Vui lòng thử lại.'
                        : flowError(model.error!),
                    action: model.busy ? null : model.refresh,
                  ),
                if (model.data != null)
                  FlowForecastContent(
                    data: model.data!,
                    basinName: basinName,
                    onRefresh: model.busy ? null : model.refresh,
                    followControl: kIsWeb
                        ? FlowFollowButton(
                            model: widget.follows,
                            type: 'FORECAST_LOCATION',
                            code: location.code,
                            onSignIn: widget.onSignIn,
                          )
                        : null,
                  ),
                if (!kIsWeb && model.data != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FlowFollowButton(
                      model: widget.follows,
                      type: 'FORECAST_LOCATION',
                      code: location.code,
                      onSignIn: widget.onSignIn,
                    ),
                  ),
                ListenableBuilder(
                  listenable: widget.follows,
                  builder: (context, _) => widget.follows.error == null
                      ? const SizedBox.shrink()
                      : Text(
                          flowError(widget.follows.error!),
                          style: AppTypography.secondary,
                        ),
                ),
                if (kIsWeb) const FluidFooter(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
