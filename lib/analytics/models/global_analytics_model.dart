import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors the `analytics/overview` global Firestore document.
/// Note: totalUsers and activeUsersToday are NOT stored here.
/// They are derived via Firestore count() aggregate queries on the
/// users/ collection — so they're always accurate and can't be inflated.
class GlobalAnalyticsModel {
  final int songsPlayedToday;
  final double listeningMinutesToday;
  final int totalSongsPlayed;
  final double totalListeningMinutes;

  const GlobalAnalyticsModel({
    this.songsPlayedToday = 0,
    this.listeningMinutesToday = 0.0,
    this.totalSongsPlayed = 0,
    this.totalListeningMinutes = 0.0,
  });

  factory GlobalAnalyticsModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return GlobalAnalyticsModel(
      songsPlayedToday: (d['songsPlayedToday'] as num?)?.toInt() ?? 0,
      listeningMinutesToday:
          (d['listeningMinutesToday'] as num?)?.toDouble() ?? 0.0,
      totalSongsPlayed: (d['totalSongsPlayed'] as num?)?.toInt() ?? 0,
      totalListeningMinutes:
          (d['totalListeningMinutes'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
