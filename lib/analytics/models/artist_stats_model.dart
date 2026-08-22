import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors an `artist_stats/{artistName}` Firestore document.
/// artistName is used directly as the document ID (e.g. "Arijit Singh").
class ArtistStatsModel {
  final String artistName; // also the doc ID
  final int plays;
  final int uniqueListeners;
  final double totalMinutes;

  const ArtistStatsModel({
    required this.artistName,
    this.plays = 0,
    this.uniqueListeners = 0,
    this.totalMinutes = 0.0,
  });

  factory ArtistStatsModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return ArtistStatsModel(
      artistName: doc.id,
      plays: (d['plays'] as num?)?.toInt() ?? 0,
      uniqueListeners: (d['uniqueListeners'] as num?)?.toInt() ?? 0,
      totalMinutes: (d['totalMinutes'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
