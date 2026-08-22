import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a `live_activity/{uid}` Firestore document.
/// Written every 20 seconds while a song is playing, deleted on pause/stop.
class LiveActivityModel {
  final String uid;
  final String currentSong;
  final String artist;
  final DateTime startedAt;
  final int progressSeconds;
  final String device;

  const LiveActivityModel({
    required this.uid,
    required this.currentSong,
    required this.artist,
    required this.startedAt,
    required this.progressSeconds,
    required this.device,
  });

  factory LiveActivityModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return LiveActivityModel(
      uid: doc.id,
      currentSong: d['currentSong'] as String? ?? '',
      artist: d['artist'] as String? ?? '',
      startedAt: (d['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      progressSeconds: (d['progressSeconds'] as num?)?.toInt() ?? 0,
      device: d['device'] as String? ?? 'unknown',
    );
  }

  Map<String, dynamic> toMap() => {
        'currentSong': currentSong,
        'artist': artist,
        'startedAt': Timestamp.fromDate(startedAt),
        'progressSeconds': progressSeconds,
        'device': device,
      };
}
