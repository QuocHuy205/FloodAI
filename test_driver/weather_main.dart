import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final folder = data?['screenshotDirectory'] as String?;
    if (folder == null) {
      throw StateError('Integration test did not report screenshot files.');
    }
    final sdk =
        Platform.environment['ANDROID_HOME'] ??
        Platform.environment['ANDROID_SDK_ROOT'];
    final device = Platform.environment['FLOODAI_TEST_DEVICE'];
    if (sdk == null || device == null) {
      throw StateError('Set ANDROID_HOME and FLOODAI_TEST_DEVICE.');
    }
    final adb = '$sdk/platform-tools/${Platform.isWindows ? 'adb.exe' : 'adb'}';
    await Directory('build/ui-check').create(recursive: true);
    final screenshotNames = data?['screenshotNames'] as List<dynamic>?;
    for (final name
        in screenshotNames ??
            [
              'weather-picker',
              'weather-main',
              'weather-daily',
              'weather-source',
            ]) {
      var saved = false;
      for (var attempt = 0; attempt < 6; attempt++) {
        final result = await Process.run(
          adb,
          [
            '-s',
            device,
            'exec-out',
            'run-as',
            'vn.edu.floodai.flood_ai',
            'cat',
            '$folder/$name.png',
          ],
          stdoutEncoding: null,
          stderrEncoding: utf8,
        );
        final bytes = result.stdout as List<int>;
        final complete =
            bytes.length > 20 &&
            bytes[0] == 137 &&
            latin1.decode(bytes.sublist(bytes.length - 20)).contains('IEND');
        if (result.exitCode == 0 && complete) {
          await File('build/ui-check/$name.png').writeAsBytes(bytes);
          saved = true;
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (!saved) {
        throw StateError('Could not export complete PNG: $name');
      }
    }
    await writeResponseData(data);
  },
);
