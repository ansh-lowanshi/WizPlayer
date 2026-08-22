import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a `daily_stats/{yyyy-MM-dd}` Firestore document.
class DailyStatsModel {
  final String dateKey;
  final int songsPlayed;
  final double listeningMinutes;
  final int activeUsers;
  final int newUsers;

  const DailyStatsModel({
    required this.dateKey,
    this.songsPlayed = 0,
    this.listeningMinutes = 0.0,
    this.activeUsers = 0,
    this.newUsers = 0,
  });

  factory DailyStatsModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return DailyStatsModel(
      dateKey: doc.id,
      songsPlayed: (d['songsPlayed'] as num?)?.toInt() ?? 0,
      listeningMinutes: (d['listeningMinutes'] as num?)?.toDouble() ?? 0.0,
      activeUsers: (d['activeUsers'] as num?)?.toInt() ?? 0,
      newUsers: (d['newUsers'] as num?)?.toInt() ?? 0,
    );
  }

  /// Returns a zero-value model for a date that has no Firestore document yet.
  factory DailyStatsModel.empty(String dateKey) =>
      DailyStatsModel(dateKey: dateKey);
}
