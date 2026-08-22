import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors the `users/{uid}` Firestore document.
class AnalyticsUserModel {
  final String uid;
  final String name;
  final DateTime createdAt;
  final DateTime lastActive;
  final double totalMinutes;
  final int totalSongsPlayed;

  const AnalyticsUserModel({
    required this.uid,
    required this.name,
    required this.createdAt,
    required this.lastActive,
    required this.totalMinutes,
    required this.totalSongsPlayed,
  });

  factory AnalyticsUserModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AnalyticsUserModel(
      uid: doc.id,
      name: d['name'] as String? ?? 'Unknown',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastActive: (d['lastActive'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalMinutes: (d['totalMinutes'] as num?)?.toDouble() ?? 0.0,
      totalSongsPlayed: (d['totalSongsPlayed'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'createdAt': Timestamp.fromDate(createdAt),
        'lastActive': Timestamp.fromDate(lastActive),
        'totalMinutes': totalMinutes,
        'totalSongsPlayed': totalSongsPlayed,
      };
}
