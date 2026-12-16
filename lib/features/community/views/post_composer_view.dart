import 'package:flutter/material.dart';
import '../../../core/navigation/leave_guard.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../areas/models/area.dart';
import '../../areas/repositories/areas_repository.dart';
import '../../areas/views/areas_view.dart';
import '../models/community.dart';
import '../services/gallery_image_selector.dart';
import '../view_models/post_composer_view_model.dart';
import 'widgets/post_attachments.dart';

class PostComposerView extends StatefulWidget {
  const PostComposerView({
    super.key,
    required this.model,
    required this.areas,
    required this.gallery,
    required this.registerLeaveGuard,
    required this.onMine,
    this.initialArea,
  });
  final PostComposerViewModel model;
  final AreasRepository areas;
  final GalleryImageSelector gallery;
  final ValueChanged<LeaveGuard?> registerLeaveGuard;
  final VoidCallback onMine;
  final Area? initialArea;
  @override
  State<PostComposerView> createState() => _PostComposerViewState();
}

class _PostComposerViewState extends State<PostComposerView> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), content = TextEditingController();
  late Area? area = widget.initialArea;
  PostType? type;
  DateTime? observedAt;
  final images = <UploadImage>[];
  bool changed = false, picking = false;
  String? imageError;
  Future<bool>? _confirmation;
  bool get dirty => changed || widget.model.createdPost != null;
  bool get locked =>
      widget.model.busy ||
      widget.model.createdPost != null ||
      widget.model.uncertain;
  @override
  void initState() {
    super.initState();
    widget.registerLeaveGuard(leaveForTab);
  }

  @override
  void dispose() {
    widget.registerLeaveGuard(null);
    title.dispose();
    content.dispose();
    widget.model.dispose();
    super.dispose();
  }

  Future<bool> confirmLeave() async {
    if (widget.model.busy || picking) return false;
    if (!dirty || widget.model.complete) return true;
    if (_confirmation != null) return _confirmation!;
    _confirmation = showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Rời màn hình đăng bài?'),
        content: Text(
          widget.model.createdPost == null
              ? 'Nội dung chưa gửi sẽ bị bỏ.'
              : 'Bài đã được tạo trên máy chủ. Những ảnh chưa gửi trên màn hình này sẽ bị bỏ; bạn có thể kiểm tra bài của mình.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rời màn hình'),
          ),
        ],
      ),
    ).then((value) => value ?? false);
    final answer = await _confirmation!;
    _confirmation = null;
    return answer;
  }

  Future<bool> leaveForTab() async {
    if (!await confirmLeave()) return false;
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    return true;
  }

  Future<void> back() async {
    if (await confirmLeave() && mounted) Navigator.pop(context);
  }

  Future<void> chooseArea() async {
    final chosen = await Navigator.of(context).push<Area>(
      MaterialPageRoute(
        builder: (_) => AreasView(repository: widget.areas, picker: true),
      ),
    );
    if (mounted && chosen != null) {
      setState(() {
        area = chosen;
        changed = true;
      });
    }
  }

  Future<void> chooseTime() async {
    final now = DateTime.now();
    const vietnamOffset = Duration(hours: 7);
    final clock = isFloodMobile ? now.toUtc().add(vietnamOffset) : now;
    final current = observedAt;
    final initial = current == null
        ? clock
        : isFloodMobile
        ? current.toUtc().add(vietnamOffset)
        : current;
    final date = await showDatePicker(
      context: context,
      initialDate: DateUtils.dateOnly(initial),
      firstDate: DateTime(1),
      lastDate: DateUtils.dateOnly(clock),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time != null && mounted) {
      setState(() {
        observedAt = (isFloodMobile ? DateTime.utc : DateTime.new)(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ).subtract(isFloodMobile ? vietnamOffset : Duration.zero);
        changed = true;
      });
    }
  }

  Future<void> pick({bool recovered = false}) async {
    if (locked || picking) return;
    setState(() {
      picking = true;
      imageError = null;
    });
    try {
      final selected = recovered
          ? await widget.gallery.takeRecovered()
          : await widget.gallery.pick();
      if (!mounted) return;
      if (images.length + selected.length > 5) {
        throw const FormatException('Mỗi bài tối đa 5 ảnh.');
      }
      setState(() {
        images.addAll(selected);
        if (selected.isNotEmpty) changed = true;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => imageError = e is FormatException
              ? e.message
              : 'Chưa chọn được ảnh. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    if (widget.model.createdPost == null) {
      final state = form.currentState!;
      if (isFloodMobile) {
        final invalid = state.validateGranularly();
        if (invalid.isNotEmpty) {
          final field = invalid.first;
          if (field.mounted) {
            await Scrollable.ensureVisible(
              field.context,
              alignment: .18,
              duration: MobileMotion.reduced(context)
                  ? Duration.zero
                  : MobileMotion.control,
            );
          }
          return;
        }
      } else if (!state.validate()) {
        return;
      }
    }
    if (area == null || type == null || observedAt == null) return;
    await widget.model.submit(
      PostInput(
        areaId: area!.id,
        title: title.text.trim(),
        content: content.text.trim(),
        type: type!,
        observedAt: observedAt!,
      ),
      images,
    );
    if (mounted && widget.model.complete) await finish();
  }

  Future<void> finish() async {
    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đã gửi bài viết để duyệt'),
        content: const Text(
          'Bài viết và ảnh chỉ công khai sau khi được quản trị viên duyệt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
    if (mounted) {
      Navigator.pop(context, true);
      widget.onMine();
    }
  }

  Future<void> skipRemainingImages() async {
    final skip = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Bỏ qua ảnh chưa gửi?'),
        content: const Text(
          'Bài viết và những ảnh đã tải thành công vẫn được giữ để duyệt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bỏ qua ảnh'),
          ),
        ],
      ),
    );
    if (skip == true && mounted) {
      widget.model.finishWithoutRemainingImages();
      if (widget.model.complete) await finish();
    }
  }

  String? errorFor(String field) {
    final errors = widget.model.error?.fieldErrors;
    return errors?[field]?.join('\n') ??
        errors?[field[0].toUpperCase() + field.substring(1)]?.join('\n');
  }

  Widget _submitButton() => FilledButton(
    key: const ValueKey('post-submit'),
    onPressed: widget.model.busy || widget.model.uncertain || picking
        ? null
        : submit,
    child: Text(
      widget.model.createdPost == null
          ? isFloodMobile
                ? 'Gửi bài'
                : 'Gửi duyệt'
          : 'Thử tải lại ảnh',
    ),
  );

  Widget _fields(BuildContext context, List<Widget> children) {
    final padding = const EdgeInsets.fromLTRB(
      16,
      16,
      16,
      20,
    ).withBottomInsetOf(context);
    if (!isFloodMobile) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          32,
        ).withBottomInsetOf(context),
        children: children,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        Material(
          color: MobileColors.surface,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: _submitButton(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.model, widget.gallery]),
    builder: (context, _) => PopScope(
      canPop: !dirty && !widget.model.busy && !picking,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: isFloodMobile
              ? IconButton(
                  tooltip: 'Đóng',
                  onPressed: back,
                  icon: const Icon(Icons.close_rounded),
                )
              : BackButton(onPressed: back),
          title: const Text('Đăng bài'),
        ),
        body: AppContentWidth(
          child: Form(
            key: form,
            child: _fields(context, [
              if (!isFloodMobile) ...[
                const Text(
                  'Chia sẻ tình hình bạn trực tiếp quan sát tại địa phương để mọi người tham khảo.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: 24),
              ],
              FormField<Area>(
                validator: (_) => area == null ? 'Chọn khu vực.' : null,
                builder: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Khu vực', style: AppTypography.label),
                    if (isFloodMobile)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: MobileColors.surface,
                          ),
                          onPressed: locked ? null : chooseArea,
                          icon: const Icon(Icons.location_on_outlined),
                          label: Text(area?.name ?? 'Chọn khu vực'),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: locked ? null : chooseArea,
                        icon: const Icon(AppIcons.locationOnOutlined),
                        label: Text(area?.name ?? 'Chọn khu vực'),
                      ),
                    if (state.hasError)
                      Text(
                        state.errorText!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                  ],
                ),
              ),
              SizedBox(height: isFloodMobile ? 12 : 16),
              FormField<PostType>(
                validator: (_) => type == null ? 'Chọn loại thông tin.' : null,
                builder: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Loại thông tin', style: AppTypography.label),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final choice in PostType.values)
                          ChoiceChip(
                            label: Text(choice.label),
                            selected: type == choice,
                            side: isFloodMobile ? BorderSide.none : null,
                            showCheckmark: isFloodMobile ? false : null,
                            shape: isFloodMobile
                                ? MobileSpec.controlShape
                                : null,
                            backgroundColor: isFloodMobile
                                ? MobileSpec.secondarySurface
                                : null,
                            selectedColor: isFloodMobile
                                ? MobileSpec.selectedSurface
                                : null,
                            labelStyle: isFloodMobile && type == choice
                                ? const TextStyle(
                                    color: MobileSpec.selectedText,
                                  )
                                : null,
                            onSelected: locked
                                ? null
                                : (_) => setState(() {
                                    type = choice;
                                    changed = true;
                                  }),
                          ),
                      ],
                    ),
                    if (state.hasError)
                      Text(
                        state.errorText!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('post-title'),
                controller: title,
                enabled: !locked,
                maxLength: 160,
                decoration: InputDecoration(
                  labelText: 'Tiêu đề',
                  hintText: isFloodMobile
                      ? 'Tóm tắt tình hình tại khu vực'
                      : null,
                  floatingLabelBehavior: isFloodMobile
                      ? FloatingLabelBehavior.always
                      : null,
                  fillColor: isFloodMobile ? MobileColors.surface : null,
                  errorText: errorFor('title'),
                ),
                onChanged: (_) => setState(() => changed = true),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nhập tiêu đề.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('post-content'),
                controller: content,
                enabled: !locked,
                minLines: isFloodMobile ? 3 : null,
                maxLines: 5,
                maxLength: 5000,
                decoration: InputDecoration(
                  labelText: 'Nội dung',
                  hintText: isFloodMobile
                      ? 'Mô tả những gì bạn trực tiếp quan sát'
                      : null,
                  floatingLabelBehavior: isFloodMobile
                      ? FloatingLabelBehavior.always
                      : null,
                  fillColor: isFloodMobile ? MobileColors.surface : null,
                  errorText: errorFor('content'),
                ),
                onChanged: (_) => setState(() => changed = true),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nhập nội dung.' : null,
              ),
              const SizedBox(height: 16),
              FormField<DateTime>(
                validator: (_) => observedAt == null
                    ? 'Chọn thời điểm ghi nhận.'
                    : observedAt!.isAfter(DateTime.now())
                    ? 'Thời điểm ghi nhận không thể ở tương lai.'
                    : null,
                builder: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Thời điểm ghi nhận',
                      style: AppTypography.label,
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('post-time'),
                      onPressed: locked ? null : chooseTime,
                      icon: const Icon(AppIcons.calendarTodayOutlined),
                      label: Text(
                        observedAt == null
                            ? 'Chọn ngày và giờ'
                            : isFloodMobile
                            ? "${DateFormat('HH:mm · dd/MM/yyyy').format(observedAt!.toUtc().add(const Duration(hours: 7)))} · giờ VN"
                            : "${DateFormat('HH:mm · dd/MM/yyyy').format(observedAt!)} (giờ thiết bị)",
                      ),
                    ),
                    if (state.hasError)
                      Text(
                        state.errorText!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PostAttachments(
                images: images,
                locked: locked,
                picking: picking,
                hasRecovered: widget.gallery.hasRecovered,
                error: imageError,
                onPick: () => pick(),
                onRecover: () => pick(recovered: true),
                onRemove: (index) => setState(() {
                  images.removeAt(index);
                  changed = true;
                }),
              ),
              const SizedBox(height: 16),
              if (isFloodMobile)
                const Text(
                  'Bài viết sẽ hiển thị công khai sau khi được kiểm duyệt.',
                  textAlign: TextAlign.center,
                  style: AppTypography.secondary,
                )
              else
                const AppSurface(
                  child: Text(
                    'Bài viết và ảnh chỉ công khai sau khi được quản trị viên duyệt.',
                    style: AppTypography.secondary,
                  ),
                ),
              if (widget.model.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: InlineNotice(
                    message: widget.model.uncertain
                        ? 'Chưa xác nhận được kết quả gửi. Hãy kiểm tra Bài của tôi trước khi gửi lại.'
                        : '${widget.model.createdPost == null ? '' : 'Bài đã được tạo, còn ảnh chưa tải xong. '}${widget.model.error!.message}',
                  ),
                ),
              if (widget.model.createdPost != null || widget.model.uncertain)
                TextButton(
                  onPressed: widget.model.busy ? null : widget.onMine,
                  child: const Text('Xem bài của tôi'),
                ),
              if (widget.model.createdPost != null &&
                  !widget.model.uncertain &&
                  widget.model.pendingImages.isNotEmpty &&
                  !widget.model.busy)
                TextButton(
                  onPressed: skipRemainingImages,
                  child: const Text('Bỏ qua ảnh chưa gửi'),
                ),
              const SizedBox(height: 16),
              if (widget.model.busy) const LinearProgressIndicator(),
              if (!isFloodMobile) _submitButton(),
            ]),
          ),
        ),
      ),
    ),
  );
}
