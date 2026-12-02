import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

typedef WeatherMotionFactory = WeatherMotion Function(String asset);

/// A small adapter keeps lifecycle/race tests independent of native decoders.
abstract class WeatherMotion extends ChangeNotifier {
  bool get ready;
  bool get failed;
  Size get size;
  Future<void> initialize();
  Future<void> play();
  Future<void> pause();
  Future<void> close();
  Widget view();
}

class AssetWeatherMotion extends WeatherMotion {
  AssetWeatherMotion(String asset) : _controller = _videoController(asset) {
    _controller.addListener(_changed);
  }
  static VideoPlayerController _videoController(String asset) {
    final options = VideoPlayerOptions(mixWithOthers: true);
    // Landscape clips live in web/ so the Android APK does not include them.
    return kIsWeb && asset.startsWith('weather/')
        ? VideoPlayerController.networkUrl(
            Uri.parse(asset),
            videoPlayerOptions: options,
          )
        : VideoPlayerController.asset(asset, videoPlayerOptions: options);
  }

  final VideoPlayerController _controller;
  void _changed() => notifyListeners();
  @override
  bool get ready => _controller.value.isInitialized;
  @override
  bool get failed => _controller.value.hasError;
  @override
  Size get size => _controller.value.size;
  @override
  Future<void> initialize() async {
    await _controller.initialize();
    await _controller.setVolume(0);
    await _controller.setLooping(true);
  }

  @override
  Future<void> play() => _controller.play();
  @override
  Future<void> pause() => _controller.pause();
  @override
  Future<void> close() async {
    _controller.removeListener(_changed);
    await _controller.dispose();
    super.dispose();
  }

  @override
  Widget view() => VideoPlayer(_controller);
}
