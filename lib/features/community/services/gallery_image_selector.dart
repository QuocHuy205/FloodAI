import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../models/community.dart';

class GalleryImageSelector extends ChangeNotifier {
  final _picker = ImagePicker();
  bool _disposed = false;
  List<XFile> _recovered = [];
  bool get hasRecovered => _recovered.isNotEmpty;
  Future<void> recover() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final result = await _picker.retrieveLostData();
      if (_disposed) return;
      _recovered = result.files ?? [];
      notifyListeners();
    } catch (_) {
      /* Normal picker remains available when recovery fails. */
    }
  }

  Future<List<UploadImage>> pick() async =>
      _read(await _picker.pickMultiImage(requestFullMetadata: false));
  Future<List<UploadImage>> takeRecovered() async {
    final files = _recovered;
    _recovered = [];
    notifyListeners();
    return _read(files);
  }

  @override
  void dispose() {
    _disposed = true;
    _recovered = [];
    super.dispose();
  }

  Future<List<UploadImage>> _read(List<XFile> files) async {
    if (files.length > 5) throw const FormatException('Mỗi bài tối đa 5 ảnh.');
    final result = <UploadImage>[];
    for (final file in files) {
      final extension = file.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        throw const FormatException('Chọn ảnh JPEG, PNG hoặc WebP.');
      }
      if (await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Mỗi ảnh tối đa 5 MiB.');
      }
      final bytes = await file.readAsBytes();
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      final png =
          bytes.length >= 8 &&
          listEquals(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final webp =
          bytes.length >= 12 &&
          String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
          String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
      if (!(jpeg || png || webp)) {
        throw const FormatException(
          'Ảnh không hợp lệ. Chọn JPEG, PNG hoặc WebP khác.',
        );
      }
      result.add(UploadImage(file.name, bytes));
    }
    return result;
  }
}
