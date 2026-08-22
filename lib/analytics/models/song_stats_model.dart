import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a `song_stats/{songId}` Firestore document.
class SongStatsModel {
  final String songId;
  final String title;
  final String artist;
  final int plays;
  final int uniqueListeners;
  final double totalMinutes;

  const SongStatsModel({
    required this.songId,
    required this.title,
    required this.artist,
    this.plays = 0,
    this.uniqueListeners = 0,
    this.totalMinutes = 0.0,
  });

  factory SongStatsModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return SongStatsModel(
      songId: doc.id,
      title: d['title'] as String? ?? '',
      artist: d['artist'] as String? ?? '',
      plays: (d['plays'] as num?)?.toInt() ?? 0,
      uniqueListeners: (d['uniqueListeners'] as num?)?.toInt() ?? 0,
      totalMinutes: (d['totalMinutes'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
