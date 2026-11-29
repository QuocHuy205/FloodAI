import 'package:flutter/material.dart';
import '../../../../shared/widgets/data_state.dart';

class WeatherLoading extends StatelessWidget {
  const WeatherLoading({super.key, this.onPhoto = true});
  final bool onPhoto;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Đang tải thời tiết',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBlock(height: 40, width: 110, onPhoto: onPhoto),
        const SizedBox(height: 12),
        SkeletonBlock(height: 24, width: 180, onPhoto: onPhoto),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SkeletonBlock(height: 56, onPhoto: onPhoto),
          ),
        const LinearProgressIndicator(minHeight: 2),
      ],
    ),
  );
}
