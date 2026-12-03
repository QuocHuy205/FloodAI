import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/flood_brand_art.dart';

class AuthHero extends StatelessWidget {
  const AuthHero({
    super.key,
    required this.height,
    required this.compact,
    required this.register,
    required this.onBack,
  });

  final double height;
  final bool compact, register;
  final VoidCallback? onBack;

  static const sky = Color(0xFFEFF7FD);

  @override
  Widget build(BuildContext context) {
    if (isFloodMobile) return _mobile(context);
    final back = IconButton(
      onPressed: onBack,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      icon: const Icon(Icons.chevron_left, size: 26),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
      ),
    );
    final wordmark = Text.rich(
      const TextSpan(
        text: 'Flood',
        children: [
          TextSpan(
            text: 'AI',
            style: TextStyle(color: AppColors.primary),
          ),
        ],
      ),
      style: TextStyle(
        color: AppColors.text,
        fontSize: compact ? 25 : 37,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -1.1,
      ),
    );
    if (compact) {
      return ColoredBox(
        color: AppColors.surfaceSecondary,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 24, 9),
          child: Row(
            children: [
              back,
              const SizedBox(width: 12),
              const FloodBrandMark(size: 32),
              const SizedBox(width: 8),
              Expanded(child: wordmark),
            ],
          ),
        ),
      );
    }
    final textExtra = MediaQuery.textScalerOf(context).scale(37) - 37;
    return SizedBox(
      height: height + textExtra,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [sky, Color(0xFFF2F8FC), Colors.white],
              ),
            ),
          ),
          if (!register)
            Positioned(
              top: height * .46 + textExtra,
              bottom: 4,
              left: 0,
              right: 0,
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      floodLakeAsset,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, .25),
                      cacheWidth: 1050,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.expand(),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFF1F8FD), Color(0x00F1F8FD)],
                          stops: [0, .46],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: height * (register ? .51 : .67) + textExtra,
            bottom: 0,
            left: 0,
            right: 0,
            child: FloodWaves(overPhoto: !register),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00FFFFFF), Colors.white],
                ),
              ),
            ),
          ),
          PositionedDirectional(top: 8, start: 16, child: back),
          Positioned(
            left: 24,
            right: 24,
            top: height * .265,
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FloodBrandMark(),
                      const SizedBox(width: 10),
                      wordmark,
                    ],
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'Thời tiết · Thủy văn · Nguy cơ ngập',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.primary, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobile(BuildContext context) => SizedBox(
    height: compact
        ? 94 +
              MediaQuery.textScalerOf(context).scale(32) +
              MediaQuery.paddingOf(context).top
        : height + MediaQuery.paddingOf(context).top,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/weather/posters/mobile_partly_day.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(.15, -.23),
          cacheWidth: 720,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x55233D55), Color(0xA91B3E55)],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              compact ? 5 : 10,
              18,
              compact ? 8 : 19,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: onBack,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back_rounded, size: 21),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x35CBE6F7),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                ),
                Row(
                  children: [
                    const FloodBrandMark(size: 39),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'FloodAI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
