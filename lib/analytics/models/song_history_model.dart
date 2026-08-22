import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a `song_history/{autoId}` Firestore document.
class SongHistoryModel {
  final String uid;
  final String songId;
  final String title;
  final String artist;
  final String album;
  final int duration;      // total song duration in seconds
  final int playedSeconds; // how many seconds the user actually listened
  final DateTime playedAt;
  final String source;     // e.g. "mobile"

  const SongHistoryModel({
    required this.uid,
    required this.songId,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.playedSeconds,
    required this.playedAt,
    this.source = 'mobile',
  });

  factory SongHistoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SongHistoryModel(
      uid: d['uid'] as String,
      songId: d['songId'] as String,
      title: d['title'] as String? ?? '',
      artist: d['artist'] as String? ?? '',
      album: d['album'] as String? ?? '',
      duration: (d['duration'] as num?)?.toInt() ?? 0,
      playedSeconds: (d['playedSeconds'] as num?)?.toInt() ?? 0,
      playedAt: (d['playedAt'] as Timestamp).toDate(),
      source: d['source'] as String? ?? 'mobile',
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'songId': songId,
        'title': title,
        'artist': artist,
        'album': album,
        'duration': duration,
        'playedSeconds': playedSeconds,
        'playedAt': Timestamp.fromDate(playedAt),
        'source': source,
      };
}
