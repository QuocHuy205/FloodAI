import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/flood_brand_art.dart';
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

  Future<void> _info(BuildContext context, String title, String message) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );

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
                    onTap: () => open(openLocationSettings),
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
  }) => [
    _ProfileRow(
      Icons.location_on_outlined,
      'Quyền vị trí',
      onTap: openLocationSettings,
    ),
    if (!guest)
      _ProfileRow(
        Icons.notifications_none_rounded,
        'Thông báo',
        onTap: () => _info(
          context,
          'Thông báo',
          'FloodAI hiện chưa gửi thông báo đẩy. Bạn có thể xem dữ liệu mới trong ứng dụng.',
        ),
      ),
    _ProfileRow(
      Icons.info_outline_rounded,
      'Giới thiệu FloodAI',
      onTap: () => _info(
        context,
        'Giới thiệu FloodAI',
        'FloodAI tổng hợp dự báo thời tiết, lưu lượng sông và ghi nhận từ cộng đồng.',
      ),
    ),
    _ProfileRow(
      Icons.storage_outlined,
      'Nguồn dữ liệu',
      onTap: () => _info(
        context,
        'Nguồn dữ liệu',
        'Thời tiết từ Open-Meteo. Dự báo lưu lượng sông từ GloFAS qua Open-Meteo. Các ghi nhận Cộng đồng do người dùng chia sẻ.',
      ),
    ),
    if (guest)
      _ProfileRow(
        Icons.phone_android_outlined,
        'Phiên bản ứng dụng',
        value: _appVersion,
        onTap: () =>
            _info(context, 'Phiên bản ứng dụng', 'FloodAI $_appVersion'),
      ),
  ];

  Future<void> _editName(BuildContext context, Account user) async {
    var name = user.displayName;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đổi tên hiển thị'),
        content: TextFormField(
          initialValue: name,
          maxLength: 100,
          onChanged: (value) => name = value,
          decoration: const InputDecoration(labelText: 'Tên hiển thị'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (name.trim().isNotEmpty) Navigator.of(context).pop(name);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (context.mounted && result != null) await model.updateName(result);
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

  List<Widget> _signedIn(BuildContext context, Account user) {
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
      _accountCard(context, user),
      const _SectionLabel('Theo dõi của tôi'),
      for (final row in [
        _ProfileRow(
          AppIcons.bookmarksOutlined,
          'Khu vực đang theo dõi',
          value: areaCount,
          onTap: openFollowedAreas,
        ),
        _ProfileRow(
          AppIcons.waterOutlined,
          'Điểm sông ngòi đã lưu',
          value: flowCount,
          onTap: openSavedForecasts,
        ),
        _ProfileRow(
          AppIcons.forumOutlined,
          'Bài viết của tôi',
          onTap: openMyPosts,
        ),
      ])
        _ProfileMenu(rows: [row]),
      const _SectionLabel('Tài khoản & cài đặt', top: 22),
      _ProfileMenu(
        rows: [
          _ProfileRow(
            Icons.lock_outline_rounded,
            'Đổi mật khẩu',
            onTap: model.busy
                ? null
                : () => showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) =>
                        ProfilePasswordDialog(session: model.session),
                  ),
          ),
          ..._information(context, guest: false),
        ],
      ),
      const SizedBox(height: 24),
      _ProfileMenu(
        rows: [
          _ProfileRow(
            Icons.logout_rounded,
            'Đăng xuất',
            color: AppColors.error,
            chevron: false,
            onTap: model.busy ? null : model.logout,
          ),
        ],
      ),
    ];
  }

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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, model.session, areas, flows]),
    builder: (context, _) {
      final user = model.session.user;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cá nhân'),
          titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
          actions: [
            IconButton(
              onPressed: () => _settings(context),
              tooltip: 'Cài đặt',
              icon: const Icon(Icons.settings_outlined, size: 27),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: model.session.restoring
            ? const Center(child: CircularProgressIndicator())
            : AsyncBody(
                model: model,
                child: AppContentWidth(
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
        style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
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
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: AppColors.border),
      borderRadius: BorderRadius.all(Radius.circular(20)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0)
            const Padding(
              padding: EdgeInsets.only(left: 54, right: 12),
              child: Divider(),
            ),
          row,
        ],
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
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color ?? AppColors.primary),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 14, color: color),
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 8),
                Text(
                  value!,
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
              if (chevron) ...[
                const SizedBox(width: 5),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.secondaryText,
                  size: 21,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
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
