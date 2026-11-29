import '../../../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class LocationSelector extends StatelessWidget {
  const LocationSelector({super.key, required this.name, required this.onTap});
  final String? name;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Chọn khu vực hiện tại: ${name ?? 'Chưa chọn'}',
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('weather-location'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final large = MediaQuery.textScalerOf(context).scale(16) > 22;
                final location = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.locationOnOutlined, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        name ?? 'Chọn địa phương',
                        style: AppTypography.heading.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                );
                final action = Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Chọn khu vực',
                      style: AppTypography.label.copyWith(color: Colors.white),
                    ),
                    const SizedBox(width: 4),
                    const Icon(AppIcons.expandMore, size: 18),
                  ],
                );
                return large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [location, const SizedBox(height: 8), action],
                      )
                    : Row(
                        children: [
                          Expanded(child: location),
                          const SizedBox(width: 8),
                          action,
                        ],
                      );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
