import '../../../core/network/json.dart';
import 'area.dart';

/// The follow contract has no weather coordinates. Their absence is not a
/// statement that the administrative area has no weather coverage.
class FollowedArea {
  FollowedArea.fromJson(Json json)
    : area = Area.fromJson(json),
      followedAt = json.instant('followedAt');
  final Area area;
  final DateTime followedAt;
}
