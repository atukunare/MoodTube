import 'package:moodtube/models/video_item.dart';

/// One local playback event — powers Recent Plays and the weekly mood report.
class PlayHistoryEntry {
  const PlayHistoryEntry({
    required this.item,
    required this.playedAt,
    required this.moodId,
  });

  final VideoItem item;
  final DateTime playedAt;
  final String moodId;

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'playedAt': playedAt.toIso8601String(),
        'moodId': moodId,
      };

  factory PlayHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PlayHistoryEntry(
      item: VideoItem.fromJson(json['item'] as Map<String, dynamic>),
      playedAt: DateTime.tryParse(json['playedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      moodId: (json['moodId'] as String?) ?? 'study_work',
    );
  }
}

/// One mood's share of plays in the last 7 days.
class WeeklyMoodShare {
  const WeeklyMoodShare({
    required this.moodId,
    required this.count,
    required this.fraction,
  });

  final String moodId;
  final int count;

  /// 0.0–1.0 of all weekly plays.
  final double fraction;
}
