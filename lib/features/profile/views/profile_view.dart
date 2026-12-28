import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/flood_brand_art.dart';
import '../../../shared/widgets/fluid_controls.dart';
import '../../../shared/widgets/mobile_sheet.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../areas/view_models/followed_areas_view_model.dart';
import '../../auth/models/account.dart';
import '../../flow/view_models/flow_view_models.dart';
import '../view_models/profile_view_model.dart';
import 'profile_password_dialog.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.model,
    required this.areas,
    required this.flows,
    required this.onSignIn,
    required this.onRegister,
    required this.openConnection,
    required this.openLocationSettings,
    required this.openFollowedAreas,
    required this.openSavedForecasts,
    required this.openMyPosts,
  });

  final ProfileViewModel model;
  final FollowedAreasViewModel areas;
  final FlowFollowsViewModel flows;
  final VoidCallback onSignIn, onRegister, openConnection, openLocationSettings;
  final VoidCallback openFollowedAreas, openSavedForecasts, openMyPosts;

  static const _appVersion = 'v1.0.0'; // pubspec.yaml version name.

  Future<void> _info(
    BuildContext context,
    String title,
    String message, {
    IconData icon = Icons.info_outline_rounded,
  }) {
    Widget dialog(BuildContext context) => AlertDialog(
      scrollable: kIsWeb || isFloodMobile,
      title: kIsWeb
          ? FluidDialogHeading(title: title, icon: icon)
          : Text(title),
      content: SizedBox(width: kIsWeb ? 384 : null, child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
    return kIsWeb
        ? showFluidDialog<void>(context: context, builder: dialog)
        : showDialog<void>(context: context, builder: dialog);
  }

  void _locationSettings(BuildContext context) {
    if (kIsWeb) {
      _info(
        context,
        'Quyền vị trí',
        'Mở cài đặt của trang ở cạnh thanh địa chỉ, cho phép Vị trí rồi thử lại trong Thời tiết. Bạn vẫn có thể chọn khu vực thủ công.',
        icon: Icons.location_on_outlined,
      );
    } else if (isFloodMobile) {
      _mobilePermissions(context);
    } else {
      openLocationSettings();
    }
  }

  Future<void> _settings(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      void open(VoidCallback action) {
        Navigator.of(sheetContext).pop();
        action();
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: Text('Cài đặt', style: AppTypography.heading),
              ),
              _ProfileMenu(
                rows: [
                  _ProfileRow(
                    Icons.location_on_outlined,
                    'Quyền vị trí',
                    onTap: () => open(() => _locationSettings(context)),
                  ),
                  _ProfileRow(
                    Icons.settings_ethernet,
                    'Kiểm tra kết nối',
                    onTap: () => open(openConnection),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  List<_ProfileRow> _information(
    BuildContext context, {
    required bool guest,
    bool includeVersion = true,
  }) => [
    _ProfileRow(
      Icons.location_on_outlined,
      'Quyền vị trí',
      onTap: () => _locationSettings(context),
    ),
    if (!guest && !kIsWeb) _notificationRow(context),
    if (kIsWeb)
      _ProfileRow(
        Icons.storage_outlined,
        'Nguồn dữ liệu',
        value: 'Open-Meteo · GloFAS',
        onTap: () => _dataSources(context),
      ),
    _ProfileRow(
      Icons.info_outline_rounded,
      'Giới thiệu FloodAI',
      onTap: () => isFloodMobile
          ? _mobileSources(context)
          : _info(
              context,
              'Giới thiệu FloodAI',
              'FloodAI tổng hợp dự báo thời tiết, lưu lượng sông và ghi nhận từ cộng đồng.',
            ),
    ),
    if (!kIsWeb && !isFloodMobile)
      _ProfileRow(
        Icons.storage_outlined,
        'Nguồn dữ liệu',
        onTap: () => _dataSources(context),
      ),
    if (kIsWeb)
      _ProfileRow(
        Icons.settings_ethernet,
        'Kiểm tra kết nối',
        onTap: openConnection,
      ),
    if (includeVersion && (guest || kIsWeb))
      _ProfileRow(
        kIsWeb
            ? Icons.check_circle_outline_rounded
            : Icons.phone_android_outlined,
        'Phiên bản ứng dụng',
        value: _appVersion,
        chevron: !kIsWeb,
        onTap: kIsWeb
            ? null
            : () =>
                  _info(context, 'Phiên bản ứng dụng', 'FloodAI $_appVersion'),
      ),
  ];

  _ProfileRow _notificationRow(BuildContext context) => _ProfileRow(
    Icons.notifications_none_rounded,
    'Thông báo',
    onTap: () => isFloodMobile
        ? _mobilePermissions(context)
        : _info(
            context,
            'Thông báo',
            'FloodAI hiện chưa gửi thông báo đẩy. Bạn có thể xem dữ liệu mới trong ứng dụng.',
            icon: Icons.notifications_none_rounded,
          ),
  );

  Future<void> _dataSources(BuildContext context) => _info(
    context,
    'Nguồn dữ liệu',
    'Thời tiết từ Open-Meteo. Dự báo lưu lượng sông từ GloFAS qua Open-Meteo. Các ghi nhận Cộng đồng do người dùng chia sẻ.',
    icon: Icons.storage_outlined,
  );

  Future<void> _mobilePermissions(
    BuildContext context,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Quyền vị trí và thông báo')),
        body: ListView(
          padding: const EdgeInsets.all(MobileSpec.margin),
          children: [
            const Text('Quyền vị trí', style: MobileSpec.title),
            const SizedBox(height: 8),
            const Text(
              'Vị trí thiết bị giúp tìm khu vực dự báo gần bạn. Bạn có thể chọn khu vực thủ công.',
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Mở cài đặt vị trí'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: openLocationSettings,
            ),
            const Divider(),
            const SizedBox(height: 18),
            const Text('Thông báo', style: MobileSpec.title),
            const SizedBox(height: 8),
            const Text(
              'FloodAI hiện chưa gửi thông báo đẩy. Bạn có thể xem dữ liệu mới trong ứng dụng.',
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _mobileSources(
    BuildContext context,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Nguồn dữ liệu và giới thiệu')),
        body: ListView(
          padding: const EdgeInsets.all(MobileSpec.margin),
          children: [
            for (final (heading, description) in const [
              ('Dự báo thời tiết', 'Dữ liệu dự báo lấy từ Open-Meteo.'),
              (
                'Dự báo sông ngòi',
                'Dữ liệu lưu lượng mô hình GloFAS qua Open-Meteo. Các mức tham chiếu mô tả xu hướng của mô hình.',
              ),
              (
                'Ghi nhận cộng đồng',
                'Thông tin do người dùng chia sẻ và được kiểm duyệt trước khi công khai.',
              ),
              (
                'Giới thiệu FloodAI',
                'FloodAI tổng hợp dự báo thời tiết, lưu lượng sông và ghi nhận từ cộng đồng.',
              ),
            ]) ...[
              Text(heading, style: MobileSpec.title),
              const SizedBox(height: 6),
              Text(description),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
            ],
            const Text(
              'Phiên bản ứng dụng $_appVersion',
              style: MobileSpec.metadata,
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _editName(BuildContext context, Account user) async {
    var name = user.displayName;
    final form = GlobalKey<FormState>();
    Widget dialog(BuildContext dialogContext) {
      void submit() {
        if (kIsWeb || isFloodMobile) {
          if (form.currentState?.validate() != true) return;
          Navigator.of(dialogContext).pop(name.trim());
        } else if (name.trim().isNotEmpty) {
          Navigator.of(dialogContext).pop(name);
        }
      }

      final title = kIsWeb
          ? const FluidDialogHeading(
              title: 'Đổi tên hiển thị',
              icon: Icons.edit_outlined,
            )
          : const Text('Đổi tên hiển thị');
      final content = SizedBox(
        width: kIsWeb ? 384 : null,
        child: Form(
          key: form,
          child: TextFormField(
            initialValue: user.displayName,
            maxLength: 100,
            autofocus: kIsWeb && FluidLayout.wide(dialogContext),
            textInputAction: TextInputAction.done,
            onChanged: (value) => name = value,
            onFieldSubmitted: kIsWeb || isFloodMobile ? (_) => submit() : null,
            validator: kIsWeb || isFloodMobile
                ? (value) =>
                      (value ?? '').trim().isEmpty ? 'Nhập tên hiển thị.' : null
                : null,
            decoration: InputDecoration(
              labelText: 'Tên hiển thị',
              prefixIcon: kIsWeb || isFloodMobile
                  ? const Icon(Icons.person_outline_rounded, size: 18)
                  : null,
            ),
          ),
        ),
      );
      final actions = <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(onPressed: submit, child: const Text('Lưu')),
      ];
      if (isFloodMobile) {
        return MobileSheetContent(
          title: title,
          content: content,
          actions: actions,
        );
      }
      return AlertDialog(
        scrollable: kIsWeb,
        title: title,
        content: content,
        actions: actions,
      );
    }

    final pending = kIsWeb
        ? showFluidDialog<String>(context: context, builder: dialog)
        : isFloodMobile
        ? showMobileSheet<String>(context, builder: dialog)
        : showDialog<String>(context: context, builder: dialog);
    final result = await pending;
    if (context.mounted &&
        result != null &&
        ((!kIsWeb && !isFloodMobile) || result != user.displayName)) {
      await model.updateName(result);
    }
  }

  Widget _accountCard(BuildContext context, Account user) => Material(
    color: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 2,
    shadowColor: AppColors.text.withValues(alpha: .14),
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: model.busy ? null : () => _editName(context, user),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        child: Row(
          children: [
            const ExcludeSemantics(
              child: CircleAvatar(
                radius: 33,
                backgroundColor: AppColors.primaryContainer,
                backgroundImage: ResizeImage(
                  AssetImage(floodLakeAsset),
                  width: 1050,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    style: AppTypography.title.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user.email,
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.secondaryText,
                    ),
                  ),
                  if (user.isAdmin)
                    const Text('Quản trị viên', style: AppTypography.secondary),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.secondaryText),
          ],
        ),
      ),
    ),
  );

  _ProfileRow _passwordRow(BuildContext context) => _ProfileRow(
    Icons.lock_outline_rounded,
    'Đổi mật khẩu',
    onTap: model.busy
        ? null
        : () {
            Widget dialog(BuildContext _) =>
                ProfilePasswordDialog(session: model.session);
            if (kIsWeb) {
              showFluidDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: dialog,
              );
            } else if (isFloodMobile) {
              showMobileSheet<void>(
                context,
                dismissible: false,
                builder: dialog,
              );
            } else {
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: dialog,
              );
            }
          },
  );

  List<_ProfileRow> _followRows() {
    final areaCount = !areas.loading && areas.error == null
        ? areas.followedIds.length.toString()
        : null;
    final flowCount = flows.loaded
        ? flows.items
              .where((item) => item.type == 'FORECAST_LOCATION')
              .length
              .toString()
        : null;
    return [
      _ProfileRow(
        AppIcons.bookmarksOutlined,
        'Khu vực đang theo dõi',
        value: areaCount,
        onTap: openFollowedAreas,
      ),
      _ProfileRow(
        isFloodMobile ? Icons.water_rounded : AppIcons.waterOutlined,
        'Điểm sông ngòi đã lưu',
        value: flowCount,
        onTap: openSavedForecasts,
      ),
      _ProfileRow(
        AppIcons.forumOutlined,
        'Bài viết của tôi',
        onTap: openMyPosts,
      ),
    ];
  }

  _ProfileRow _logoutRow(BuildContext context) => _ProfileRow(
    Icons.logout_rounded,
    'Đăng xuất',
    color: kIsWeb ? context.sky.error : AppColors.error,
    chevron: false,
    onTap: model.busy ? null : model.logout,
  );

  List<Widget> _signedIn(BuildContext context, Account user) => [
    _accountCard(context, user),
    const _SectionLabel('Theo dõi của tôi'),
    for (final row in _followRows()) _ProfileMenu(rows: [row]),
    const _SectionLabel('Tài khoản & cài đặt', top: 22),
    _ProfileMenu(
      rows: [_passwordRow(context), ..._information(context, guest: false)],
    ),
    const SizedBox(height: 24),
    _ProfileMenu(rows: [_logoutRow(context)]),
  ];

  List<Widget> _guest(BuildContext context) => [
    if (model.session.restoreError != null)
      const InlineNotice(message: 'Chưa thể khôi phục phiên đăng nhập.'),
    const SizedBox(height: 29),
    const Center(child: _GuestArt()),
    const SizedBox(height: AppSpacing.lg),
    const Text(
      'Chưa đăng nhập',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.2),
    ),
    const SizedBox(height: AppSpacing.sm),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Text(
        'Đăng nhập để đồng bộ dữ liệu,\nlưu khu vực và tham gia Cộng đồng.',
        textAlign: TextAlign.center,
        style: AppTypography.secondary.copyWith(color: AppColors.secondaryText),
      ),
    ),
    const SizedBox(height: 30),
    FilledButton.icon(
      key: const ValueKey('profile-login'),
      onPressed: onSignIn,
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        minimumSize: const Size.fromHeight(48),
      ),
      icon: const Icon(Icons.login_rounded, size: 21),
      label: const Text('Đăng nhập'),
    ),
    const SizedBox(height: 10),
    OutlinedButton.icon(
      key: const ValueKey('profile-register'),
      onPressed: onRegister,
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.primary),
        minimumSize: const Size.fromHeight(48),
      ),
      icon: const Icon(Icons.person_add_alt_outlined, size: 21),
      label: const Text('Đăng ký'),
    ),
    const SizedBox(height: 28),
    _ProfileMenu(rows: _information(context, guest: true)),
  ];

  Widget _webProfile(BuildContext context, Account? user) => FluidContent(
    child: ListView(
      padding: const EdgeInsets.only(
        top: 30,
        bottom: 16,
      ).withBottomInsetOf(context),
      children: [
        const FluidPageHeader(
          title: 'Cá nhân',
          caption: 'Quản lý trải nghiệm FloodAI của bạn.',
        ),
        const SizedBox(height: 24),
        if (model.session.restoreError != null) ...[
          const InlineNotice(message: 'Chưa thể khôi phục phiên đăng nhập.'),
          const SizedBox(height: 16),
        ],
        AppResponsiveColumns(
          breakpoint: 760,
          mainFlex: 5,
          asideFlex: 7,
          gap: 24,
          main: user == null ? _webGuest(context) : _webAccount(context, user),
          aside: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (user != null) ...[
                _WebSettingsGroup(
                  title: 'Tài khoản và bảo mật',
                  rows: [_passwordRow(context), _notificationRow(context)],
                ),
                const SizedBox(height: 16),
              ],
              _WebSettingsGroup(
                title: 'Giao diện',
                rows: [
                  _ProfileRow(
                    context.night
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    'Chế độ hiển thị',
                    value: context.night ? 'Tối' : 'Sáng',
                    onTap: () => webTheme.value = context.night
                        ? ThemeMode.light
                        : ThemeMode.dark,
                  ),
                  _ProfileRow(
                    Icons.motion_photos_on_outlined,
                    'Hiệu ứng chuyển động',
                    value: webMotion.value ? 'Bật' : 'Tắt',
                    onTap: () => webMotion.value = !webMotion.value,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _WebSettingsGroup(
                title: 'Hệ thống và dữ liệu',
                rows: _information(context, guest: user == null),
              ),
            ],
          ),
        ),
        const FluidFooter(),
      ],
    ),
  );

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn có thể đăng nhập lại để đồng bộ dữ liệu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: MobileColors.error),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await model.logout();
  }

  Widget _mobileProfile(BuildContext context, Account? user) => AppContentWidth(
    webMaxWidth: 640,
    child: ListView(
      key: const PageStorageKey('mobile-profile-scroll'),
      padding: const EdgeInsets.fromLTRB(
        MobileSpec.margin,
        12,
        MobileSpec.margin,
        24,
      ).withBottomInsetOf(context),
      children: [
        if (user == null) ...[
          if (model.session.restoreError != null)
            const InlineNotice(message: 'Chưa thể khôi phục phiên đăng nhập.'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 26,
                      color: MobileSpec.muted,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Chưa đăng nhập', style: AppTypography.title),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      key: const ValueKey('profile-login'),
                      onPressed: onSignIn,
                      child: const Text('Đăng nhập'),
                    ),
                    OutlinedButton(
                      key: const ValueKey('profile-register'),
                      onPressed: onRegister,
                      child: const Text('Đăng ký'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: MobileSpec.selectedSurface,
                    foregroundColor: MobileColors.primary,
                    child: user.displayName.trim().isEmpty
                        ? const Icon(Icons.person_outline_rounded)
                        : Text(
                            user.displayName
                                .trim()
                                .characters
                                .take(2)
                                .toString()
                                .toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: MobileColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: model.busy ? null : () => _editName(context, user),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: const Text(
                    'Chỉnh sửa',
                    semanticsLabel: 'Đổi tên hiển thị',
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          _mobileShortcuts(context),
          const _SectionLabel('Tài khoản và bảo mật'),
          _ProfileMenu(rows: [_passwordRow(context)]),
        ],
        const _SectionLabel('Cài đặt và thông tin'),
        _ProfileMenu(
          rows: _information(
            context,
            guest: user == null,
            includeVersion: false,
          ),
        ),
        if (user != null) ...[
          const SizedBox(height: 18),
          _ProfileMenu(
            rows: [
              _ProfileRow(
                Icons.logout_rounded,
                'Đăng xuất',
                color: MobileColors.error,
                chevron: false,
                onTap: model.busy ? null : () => _confirmSignOut(context),
              ),
            ],
          ),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Phiên bản ứng dụng $_appVersion',
            style: MobileSpec.metadata,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );

  Widget _mobileShortcuts(BuildContext context) {
    final rows = _followRows();
    const labels = ['Khu vực', 'Sông ngòi', 'Bài viết'];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const VerticalDivider(),
            Expanded(
              child: Semantics(
                label: row.title,
                button: true,
                child: InkWell(
                  key: ValueKey('profile-shortcut-$index'),
                  onTap: row.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (row.value case final count?)
                          Text(count, style: MobileSpec.title)
                        else
                          Icon(row.icon, size: 19, color: MobileColors.primary),
                        const SizedBox(height: 4),
                        Text(
                          labels[index],
                          style: MobileSpec.metadata,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _webGuest(BuildContext context) => FluidSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: context.sky.primaryContainer,
          foregroundColor: context.sky.primary,
          child: const Icon(Icons.person_outline_rounded, size: 34),
        ),
        const SizedBox(height: 20),
        const FluidSectionTitle('Chào mừng đến FloodAI'),
        const SizedBox(height: 8),
        Text(
          'Đăng nhập để đồng bộ khu vực, điểm dự báo đã lưu và tham gia cộng đồng.',
          style: TextStyle(color: context.sky.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            FilledButton(
              key: const ValueKey('profile-login'),
              onPressed: onSignIn,
              child: Text('Đăng nhập'),
            ),
            FilledButton.tonal(
              key: const ValueKey('profile-register'),
              onPressed: onRegister,
              style: fluidTonalButtonStyle(context),
              child: Text('Đăng ký'),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _webAccount(BuildContext context, Account user) {
    final initials = user.displayName
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return FluidSurface(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    backgroundColor: context.sky.primary,
                    foregroundColor: context.sky.onPrimary,
                    radius: 25,
                    child: initials.isEmpty
                        ? const Icon(Icons.person_outline_rounded, size: 23)
                        : Text(
                            initials,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        user.displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        user.email,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.sky.onSurfaceVariant,
                        ),
                      ),
                      if (user.isAdmin)
                        Text(
                          'Quản trị viên',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.sky.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FluidIconAction(
                  label: 'Đổi tên hiển thị',
                  icon: Icons.edit_outlined,
                  onPressed: model.busy ? null : () => _editName(context, user),
                ),
              ],
            ),
          ),
          const Divider(height: 1, indent: 20, endIndent: 20),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 4),
            child: Semantics(
              header: true,
              child: Text(
                'Theo dõi của tôi',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.sky.onSurfaceVariant,
                ),
              ),
            ),
          ),
          ..._followRows(),
          const Divider(height: 1, indent: 20, endIndent: 20),
          _logoutRow(context),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, model.session, areas, flows]),
    builder: (context, _) {
      final user = model.session.user;
      return Scaffold(
        backgroundColor: kIsWeb ? Colors.transparent : null,
        appBar: kIsWeb
            ? null
            : AppBar(
                title: const Text('Cá nhân'),
                titleTextStyle: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontSize: 26, fontWeight: FontWeight.w700),
                actions: [
                  if (!isFloodMobile) ...[
                    IconButton(
                      onPressed: () => _settings(context),
                      tooltip: 'Cài đặt',
                      icon: const Icon(Icons.settings_outlined, size: 27),
                    ),
                    const SizedBox(width: 10),
                  ],
                ],
              ),
        body: model.session.restoring
            ? const Center(child: CircularProgressIndicator())
            : AsyncBody(
                model: model,
                child: kIsWeb
                    ? _webProfile(context, user)
                    : isFloodMobile
                    ? _mobileProfile(context, user)
                    : AppContentWidth(
                        webMaxWidth: 620,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            18,
                            8,
                            18,
                            26,
                          ).withBottomInsetOf(context),
                          children: user == null
                              ? _guest(context)
                              : _signedIn(context, user),
                        ),
                      ),
              ),
      );
    },
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.top = 16});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(5, top, 5, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: isFloodMobile
            ? const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MobileColors.secondary,
              )
            : AppTypography.body.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({required this.rows});

  final List<_ProfileRow> rows;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      side: isFloodMobile
          ? BorderSide.none
          : const BorderSide(color: AppColors.border),
      borderRadius: isFloodMobile
          ? BorderRadius.zero
          : const BorderRadius.all(Radius.circular(20)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0)
            Padding(
              padding: const EdgeInsets.only(left: 54, right: 12),
              child: Divider(height: isFloodMobile ? 1 : null),
            ),
          row,
        ],
      ],
    ),
  );
}

class _WebSettingsGroup extends StatelessWidget {
  const _WebSettingsGroup({required this.title, required this.rows});

  final String title;
  final List<_ProfileRow> rows;

  @override
  Widget build(BuildContext context) => FluidSurface(
    padding: const EdgeInsets.only(bottom: 7),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 13),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        for (final row in rows) ...[const Divider(height: 1), row],
      ],
    ),
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow(
    this.icon,
    this.title, {
    required this.onTap,
    this.value,
    this.color,
    this.chevron = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final String? value;
  final Color? color;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final valueText = value == null
        ? null
        : Text(
            value!,
            textAlign: kIsWeb ? TextAlign.end : null,
            style: AppTypography.secondary.copyWith(
              color: kIsWeb
                  ? context.sky.onSurfaceVariant
                  : AppColors.secondaryText,
              fontSize: 13,
            ),
          );
    return InkWell(
      onTap: onTap,
      hoverColor: kIsWeb ? context.mist : null,
      focusColor: kIsWeb ? context.sky.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kIsWeb ? 20 : 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: kIsWeb
                ? 50
                : isFloodMobile
                ? 48
                : 46,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: kIsWeb
                      ? 18
                      : isFloodMobile
                      ? 20
                      : 22,
                  color:
                      color ??
                      (kIsWeb ? context.sky.primary : AppColors.primary),
                ),
                const SizedBox(width: kIsWeb ? 12 : 15),
                Expanded(
                  flex: kIsWeb ? 2 : 1,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: color,
                      fontWeight: kIsWeb ? FontWeight.w500 : null,
                    ),
                  ),
                ),
                if (valueText != null) ...[
                  const SizedBox(width: 8),
                  if (kIsWeb) Expanded(child: valueText) else valueText,
                ],
                if (chevron) ...[
                  const SizedBox(width: kIsWeb ? 8 : 5),
                  Icon(
                    Icons.chevron_right,
                    color: kIsWeb
                        ? context.sky.primary
                        : AppColors.secondaryText,
                    size: kIsWeb ? 18 : 21,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestArt extends StatelessWidget {
  const _GuestArt();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: 228,
      height: 145,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 16,
            top: 3,
            child: SizedBox.square(
              dimension: 109,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFF0F7FC),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Positioned(
            left: 4,
            right: 3,
            bottom: 6,
            height: 103,
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(62)),
              child: ColoredBox(color: Color(0xFFEFF7FC), child: FloodWaves()),
            ),
          ),
          SizedBox.square(
            dimension: 88,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFE1F0FA),
                borderRadius: BorderRadius.all(Radius.circular(20)),
                border: Border.fromBorderSide(
                  BorderSide(color: Colors.white, width: 1.5),
                ),
              ),
              child: Icon(
                Icons.person_rounded,
                size: 59,
                color: Color(0xFF3289C0),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
