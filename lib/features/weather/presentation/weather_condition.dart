import '../../../core/theme/app_icons.dart';
import '../../../core/theme/mobile_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/weather.dart';
import 'weather_media.dart';

abstract final class WeatherCondition {
  static const codes = {
    0,
    1,
    2,
    3,
    45,
    48,
    51,
    53,
    55,
    56,
    57,
    61,
    63,
    65,
    66,
    67,
    71,
    73,
    75,
    77,
    80,
    81,
    82,
    85,
    86,
    95,
    96,
    99,
  };
  static String label(int? code) => switch (code) {
    0 => 'Trời quang',
    1 => 'Ít mây',
    2 => 'Mây rải rác',
    3 => 'Nhiều mây',
    45 || 48 => 'Sương mù',
    51 || 53 || 55 => 'Mưa phùn',
    56 || 57 => 'Mưa phùn đóng băng',
    61 => 'Mưa nhẹ',
    63 => 'Mưa vừa',
    65 => 'Mưa lớn',
    66 || 67 => 'Mưa đóng băng',
    71 || 73 || 75 || 77 => 'Tuyết rơi',
    80 || 81 || 82 => 'Mưa rào',
    85 || 86 => 'Mưa tuyết',
    95 => 'Dông',
    96 || 99 => 'Dông kèm mưa đá',
    _ => 'Chưa có thông tin thời tiết',
  };
  static IconData icon(int? code, {bool? isDay}) => kIsWeb || isFloodMobile
      ? _materialIcon(code, isDay)
      : switch (code) {
          0 || 1 =>
            isDay == null
                ? AppIcons.brightness1Outlined
                : isDay == false
                ? AppIcons.nightsStayOutlined
                : AppIcons.wbSunnyOutlined,
          2 || 3 => AppIcons.cloudOutlined,
          45 || 48 => AppIcons.foggy,
          51 ||
          53 ||
          55 ||
          56 ||
          57 ||
          61 ||
          63 ||
          65 ||
          66 ||
          67 ||
          80 ||
          81 ||
          82 => AppIcons.grain,
          71 || 73 || 75 || 77 || 85 || 86 => AppIcons.acUnitOutlined,
          95 || 96 || 99 => AppIcons.thunderstormOutlined,
          _ => AppIcons.helpOutline,
        };
  static IconData _materialIcon(int? code, bool? isDay) => switch (code) {
    0 || 1 when !kIsWeb && isDay == null => Icons.circle_outlined,
    0 => isDay == false ? Icons.nights_stay_outlined : Icons.wb_sunny_outlined,
    1 => isDay == false ? Icons.nights_stay_outlined : Icons.wb_cloudy_outlined,
    2 || 3 => Icons.cloud_outlined,
    45 || 48 => Icons.blur_on_rounded,
    51 ||
    53 ||
    55 ||
    56 ||
    57 ||
    61 ||
    63 ||
    65 ||
    66 ||
    67 ||
    80 ||
    81 ||
    82 => Icons.grain_rounded,
    71 || 73 || 75 || 77 || 85 || 86 => Icons.ac_unit_rounded,
    95 || 96 || 99 => Icons.thunderstorm_outlined,
    _ => Icons.help_outline_rounded,
  };
  static String asset(WeatherScene scene) =>
      WeatherMedia.forScene(scene).poster;
}
