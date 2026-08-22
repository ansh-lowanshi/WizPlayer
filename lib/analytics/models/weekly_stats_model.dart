import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a `weekly_stats/{yyyy-WNN}` Firestore document.
class WeeklyStatsModel {
  final String weekKey;
  final int songsPlayed;
  final double listeningMinutes;
  final int activeUsers;

  const WeeklyStatsModel({
    required this.weekKey,
    this.songsPlayed = 0,
    this.listeningMinutes = 0.0,
    this.activeUsers = 0,
  });

  factory WeeklyStatsModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return WeeklyStatsModel(
      weekKey: doc.id,
      songsPlayed: (d['songsPlayed'] as num?)?.toInt() ?? 0,
      listeningMinutes: (d['listeningMinutes'] as num?)?.toDouble() ?? 0.0,
      activeUsers: (d['activeUsers'] as num?)?.toInt() ?? 0,
    );
  }

  factory WeeklyStatsModel.empty(String weekKey) =>
      WeeklyStatsModel(weekKey: weekKey);
}
