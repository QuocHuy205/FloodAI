import 'dart:typed_data';
import '../../../core/state/view_model.dart';
import '../repositories/community_repository.dart';

class PostPhotoViewModel extends ViewModel {
  PostPhotoViewModel(this.postId, this.mediaId, this._repository);
  final int postId, mediaId;
  final CommunityRepository _repository;
  Uint8List? bytes;
  Future<void> refresh({Future<Uint8List> Function()? loadPreview}) => load(
    loadPreview ?? () => _repository.image(postId, mediaId),
    (result) => bytes = result,
  );
}
