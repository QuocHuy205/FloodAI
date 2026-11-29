import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../models/flow.dart';
import '../repositories/flow_repository.dart';
import '../view_models/flow_view_models.dart';
import 'widgets/flow_follow_button.dart';
import 'widgets/flow_forecast_content.dart';

class FlowDetailView extends StatefulWidget {
  const FlowDetailView({
    super.key,
    required this.location,
    required this.repository,
    required this.follows,
    required this.onSignIn,
  });
  final FlowLocation location;
  final FlowRepository repository;
  final FlowFollowsViewModel follows;
  final VoidCallback onSignIn;
  @override
  State<FlowDetailView> createState() => _FlowDetailViewState();
}

class _FlowDetailViewState extends State<FlowDetailView> {
  late final model = FlowForecastViewModel(widget.repository, widget.location);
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.location.name)),
    body: SafeArea(
      top: false,
      bottom: false,
      child: AppContentWidth(
        child: ListenableBuilder(
          listenable: model,
          builder: (context, _) => RefreshIndicator(
            onRefresh: model.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Text('Dự báo lưu lượng', style: AppTypography.heading),
                Text(
                  '${widget.location.code} · ${flowStatus(widget.location.status)}',
                ),
                Text('Nhánh sông: ${widget.location.branchCode}'),
                FlowFollowButton(
                  model: widget.follows,
                  type: 'FORECAST_LOCATION',
                  code: widget.location.code,
                  onSignIn: widget.onSignIn,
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
                const SizedBox(height: 12),
                if (!widget.location.supported)
                  DataState(
                    title: 'Chưa hỗ trợ dự báo tại điểm này',
                    message:
                        '${flowStatus(widget.location.status)}. Lưới: ${widget.location.gridStatus}; '
                        'ngưỡng tham chiếu: ${widget.location.thresholdStatus}. Không có số liệu thay thế.',
                  ),
                if (model.busy)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator(),
                  ),
                if (model.error != null)
                  DataState(
                    title: 'Chưa lấy được dự báo',
                    message: flowError(model.error!),
                    action: model.busy ? null : model.refresh,
                  ),
                if (model.data != null) FlowForecastContent(data: model.data!),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
