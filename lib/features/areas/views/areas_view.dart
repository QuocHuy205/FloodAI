import 'package:flutter/foundation.dart';
import '../../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../models/area.dart';
import '../repositories/areas_repository.dart';
import '../view_models/areas_view_model.dart';

class AreasView extends StatefulWidget {
  const AreasView({
    super.key,
    required this.repository,
    this.picker = false,
    this.weatherOnly = false,
    this.selectedArea,
    this.onOpenArea,
    this.saveMode = false,
    this.followedAreaIds = const {},
  });
  final AreasRepository repository;
  final bool picker, weatherOnly;
  final bool saveMode;
  final Set<int> followedAreaIds;
  final Area? selectedArea;
  final ValueChanged<Area>? onOpenArea;
  @override
  State<AreasView> createState() => _AreasViewState();
}

class _AreasViewState extends State<AreasView> {
  late final model = AreasViewModel(widget.repository);
  final _search = TextEditingController();
  @override
  void initState() {
    super.initState();
    model.search('', weatherOnly: widget.weatherOnly);
  }

  @override
  void dispose() {
    _search.dispose();
    model.dispose();
    super.dispose();
  }

  void choose(Area area) {
    if (widget.followedAreaIds.contains(area.id)) return;
    if (widget.picker) {
      Navigator.pop(context, area);
      return;
    }
    if (widget.onOpenArea != null) {
      widget.onOpenArea!(area);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(area.name)),
          body: AppContentWidth(
            child: ListView(
              padding: const EdgeInsets.all(16).withBottomInsetOf(context),
              children: [
                AppSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mã khu vực: ${area.code}'),
                      const SizedBox(height: 8),
                      Text('Cấp hành chính: ${area.level}'),
                      const SizedBox(height: 8),
                      Text(
                        area.supportsWeather
                            ? 'Đã có tọa độ thời tiết.'
                            : 'Chưa có tọa độ thời tiết.',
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
  }

  void clear() {
    _search.clear();
    model.search('', weatherOnly: widget.weatherOnly);
  }

  Widget areaRow(Area area, {bool current = false}) {
    if (isFloodMobile) {
      final saved = widget.followedAreaIds.contains(area.id);
      final selected = current || saved;
      return Material(
        color: selected ? MobileSpec.selectedSurface : Colors.white,
        borderRadius: selected
            ? BorderRadius.circular(MobileSpec.fieldRadius)
            : null,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: ValueKey('area-result-${area.id}'),
          selected: selected,
          leading: Icon(
            selected ? Icons.location_on_rounded : Icons.location_on_outlined,
            color: MobileColors.primary,
          ),
          title: Text(area.name),
          subtitle: saved
              ? const Text('Đang theo dõi')
              : current
              ? const Text('Đang xem')
              : null,
          trailing: Icon(
            selected ? Icons.check_rounded : Icons.chevron_right_rounded,
            color: MobileColors.primary,
          ),
          onTap: saved ? null : () => choose(area),
        ),
      );
    }
    return Material(
      color: kIsWeb ? context.mist : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('area-result-${area.id}'),
        onTap: widget.followedAreaIds.contains(area.id)
            ? null
            : () => choose(area),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: kIsWeb
                      ? context.sky.primaryContainer
                      : current
                      ? AppColors.primaryContainer
                      : AppColors.surfaceSecondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  AppIcons.locationOnOutlined,
                  size: 22,
                  color: kIsWeb ? context.sky.primary : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(area.name, style: AppTypography.title),
                    if (!kIsWeb ||
                        current ||
                        widget.followedAreaIds.contains(area.id)) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.followedAreaIds.contains(area.id)
                            ? 'Đang theo dõi'
                            : current
                            ? 'Khu vực hiện tại trên Thời tiết'
                            : area.code,
                        style: AppTypography.secondary.copyWith(
                          color: kIsWeb
                              ? context.sky.onSurfaceVariant
                              : AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (current || widget.followedAreaIds.contains(area.id))
                Icon(
                  AppIcons.check,
                  color: kIsWeb ? context.sky.primary : AppColors.primary,
                  semanticLabel: 'Đang chọn',
                )
              else
                Icon(
                  AppIcons.chevronRight,
                  color: kIsWeb
                      ? context.sky.onSurfaceVariant
                      : AppColors.secondaryText,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final results = (kIsWeb || isFloodMobile) && widget.selectedArea != null
          ? model.areas
                .where((area) => area.id != widget.selectedArea!.id)
                .toList(growable: false)
          : model.areas;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.picker ? 'Chọn khu vực' : 'Khu vực'),
          toolbarHeight: MediaQuery.textScalerOf(context).scale(22) > 32
              ? 88
              : 64,
        ),
        body: AppContentWidth(
          webMaxWidth: 880,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  color: kIsWeb
                      ? context.sky.surface
                      : isFloodMobile
                      ? Colors.white
                      : AppColors.surface,
                  padding: EdgeInsets.fromLTRB(
                    isFloodMobile ? MobileSpec.margin : 16,
                    12,
                    isFloodMobile ? MobileSpec.margin : 16,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kIsWeb)
                        FluidPageHeader(
                          title: widget.saveMode
                              ? 'Thêm khu vực theo dõi'
                              : 'Tìm khu vực',
                          caption:
                              'Tìm theo tên tỉnh, thành phố, xã hoặc phường.',
                        )
                      else if (!isFloodMobile)
                        const Text(
                          'Tìm tỉnh, thành phố hoặc xã, phường',
                          style: AppTypography.label,
                        ),
                      const SizedBox(height: kIsWeb ? 18 : 8),
                      TextField(
                        key: const ValueKey('area-search'),
                        controller: _search,
                        decoration: InputDecoration(
                          hintText: isFloodMobile
                              ? 'Tìm khu vực'
                              : 'Nhập tên khu vực...',
                          prefixIcon: const Icon(AppIcons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Xóa từ khóa tìm kiếm',
                                  onPressed: clear,
                                  icon: const Icon(AppIcons.close),
                                ),
                        ),
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => model.changeQuery(
                          value,
                          weatherOnly: widget.weatherOnly,
                        ),
                        onSubmitted: (value) => model.search(
                          value,
                          weatherOnly: widget.weatherOnly,
                        ),
                      ),
                      if (!isFloodMobile || widget.saveMode) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.saveMode
                              ? 'Chọn khu vực muốn theo dõi'
                              : 'Chọn nơi bạn muốn xem thông tin',
                          style: AppTypography.secondary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (widget.selectedArea != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Đang xem', style: AppTypography.label),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              isFloodMobile ? MobileSpec.fieldRadius : 16,
                            ),
                            border: isFloodMobile
                                ? null
                                : Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: .4,
                                    ),
                                  ),
                          ),
                          child: areaRow(widget.selectedArea!, current: true),
                        ),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Text(
                    model.query.isEmpty
                        ? 'Danh sách khu vực'
                        : 'Kết quả phù hợp',
                    style: AppTypography.label,
                  ),
                ),
              ),
              if (model.busy)
                SliverToBoxAdapter(
                  child: Semantics(
                    label: 'Đang tìm khu vực',
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          const LinearProgressIndicator(minHeight: 2),
                          const SizedBox(height: 12),
                          for (var i = 0; i < 3; i++)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: SkeletonBlock(height: 72),
                            ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (model.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AppSurface(
                      child: DataState(
                        title: 'Chưa tải được khu vực',
                        message: model.error!.message,
                        icon: AppIcons.wifiOffOutlined,
                        action: model.retry,
                      ),
                    ),
                  ),
                )
              else if ((isFloodMobile ? results : model.areas).isEmpty &&
                  !(isFloodMobile &&
                      model.query.isEmpty &&
                      widget.selectedArea != null))
                SliverToBoxAdapter(
                  child: DataState(
                    title: 'Không tìm thấy khu vực phù hợp',
                    message: widget.weatherOnly && model.query.isEmpty
                        ? 'Chưa có khu vực được cấu hình tọa độ thời tiết.'
                        : 'Thử điều chỉnh hoặc xóa từ khóa tìm kiếm.',
                    icon: AppIcons.searchOff,
                    action: model.query.isEmpty ? model.retry : clear,
                    actionLabel: model.query.isEmpty
                        ? 'Thử lại'
                        : 'Xóa từ khóa',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, i) => isFloodMobile
                        ? const Divider()
                        : const SizedBox(height: 8),
                    itemBuilder: (context, i) => isFloodMobile
                        ? areaRow(results[i])
                        : AppSurface(
                            padding: EdgeInsets.zero,
                            child: areaRow(
                              results[i],
                              current: widget.selectedArea?.id == results[i].id,
                            ),
                          ),
                  ),
                ),
              const SliverBottomInset(spacing: 32),
            ],
          ),
        ),
      );
    },
  );
}
