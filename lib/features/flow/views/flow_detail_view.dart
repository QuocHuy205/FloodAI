import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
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

  Future<T?> sheet<T>(String title, List<T> values, String Function(T) name) =>
      showModalBottomSheet<T>(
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
        final selected = await sheet('Chọn lưu vực', basins, (b) => b.name);
        if (selected == null || !mounted) return;
        code = selected.code;
      }
      final selected = await sheet(
        'Chọn điểm dự báo',
        locations.where((l) => l.basinCode == code).toList(),
        (l) => l.name,
      );
      if (selected == null || !mounted) return;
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
      appBar: AppBar(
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
          child: RefreshIndicator(
            onRefresh: model.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                8,
                16,
                28,
              ).withBottomInsetOf(context),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                selector(
                  'Chọn lưu vực',
                  basinName ?? 'Chọn lưu vực',
                  () => choose(basin: true),
                ),
                const SizedBox(height: 8),
                selector('Chọn điểm dự báo', location.name, choose),
                if (loadingChoices) const LinearProgressIndicator(),
                if (model.data != null)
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
                  ),
                if (model.data != null)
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
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
