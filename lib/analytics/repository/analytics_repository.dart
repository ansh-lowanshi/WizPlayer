import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wiz_player/analytics/models/access_code_model.dart';
import 'package:wiz_player/analytics/models/analytics_user_model.dart';
import 'package:wiz_player/analytics/models/artist_stats_model.dart';
import 'package:wiz_player/analytics/models/daily_stats_model.dart';
import 'package:wiz_player/analytics/models/global_analytics_model.dart';
import 'package:wiz_player/analytics/models/song_history_model.dart';
import 'package:wiz_player/analytics/models/song_stats_model.dart';
import 'package:wiz_player/analytics/models/weekly_stats_model.dart';
import 'package:wiz_player/analytics/utils/analytics_date_utils.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';

/// Pure Firestore I/O layer — no business logic, no UI code.
class AnalyticsRepository {
  AnalyticsRepository._();
  static final AnalyticsRepository instance = AnalyticsRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Collection references ─────────────────────────────────────────────────
  CollectionReference get _users => _db.collection('users');
  CollectionReference get _songHistory => _db.collection('song_history');
  CollectionReference get _songStats => _db.collection('song_stats');
  CollectionReference get _artistStats => _db.collection('artist_stats');
  CollectionReference get _dailyStats => _db.collection('daily_stats');
  CollectionReference get _weeklyStats => _db.collection('weekly_stats');
  CollectionReference get _accessCodes => _db.collection('access_codes');
  DocumentReference get _overviewDoc =>
      _db.collection('analytics').doc('overview');

  // ─── ACCESS CODES ───────────────────────────────────────────────────────────

  /// Returns the code document or null if not found.
  Future<AccessCodeModel?> getAccessCode(String code) async {
    final doc = await _accessCodes.doc(code).get();
    if (!doc.exists) return null;
    return AccessCodeModel.fromFirestore(doc);
  }

  /// Marks an access code as used and records the uid that redeemed it.
  Future<void> redeemAccessCode(String code, String uid) async {
    await _accessCodes.doc(code).update({
      'used': true,
      'usedBy': uid,
      'usedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Creates a new access code document (called from dashboard).
  Future<void> createAccessCode(String code, String? label) async {
    await _accessCodes.doc(code).set({
      'used': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (label != null && label.isNotEmpty) 'label': label,
    });
  }

  /// Deletes an access code document from Firestore.
  Future<void> deleteAccessCode(String code) async {
    await _accessCodes.doc(code).delete();
  }

  /// Stream of all access codes for the dashboard.
  Stream<List<AccessCodeModel>> watchAccessCodes() {
    return _accessCodes
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(AccessCodeModel.fromFirestore).toList());
  }

  // ─── USER DOCUMENT ──────────────────────────────────────────────────────────

  /// Returns true if a user document already exists.
  Future<bool> userExists(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists;
  }

  /// Creates the initial user document on first song play (NOT on code redemption).
  Future<void> createUserDoc(String uid, String name) async {
    await _users.doc(uid).set({
      'uid': uid,
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
      'lastActive': FieldValue.serverTimestamp(),
      'totalMinutes': 0.0,
      'totalSongsPlayed': 0,
    });
  }

  /// Deletes a user document from Firestore.
  Future<void> deleteUser(String uid) async {
    await _users.doc(uid).delete();
  }

  // ─── MAIN BATCH WRITE ───────────────────────────────────────────────────────

  /// Atomically writes all analytics for a completed song in ONE batch.
  /// A single network round-trip updates 7 Firestore documents.
  Future<void> batchWriteAnalytics({
    required String uid,
    required SongEntity song,
    required int playedSeconds,
    required double minutes,
    required DateTime playedAt,
    required bool
    isFirstSongEver, // true → also create user doc & count newUser
    required String userName,
  }) async {
    final dayKey = AnalyticsDateUtils.getDayKey(playedAt);
    final weekKey = AnalyticsDateUtils.getWeekKey(playedAt);
    final batch = _db.batch();

    // 1. song_history — new document
    final historyRef = _songHistory.doc();
    batch.set(
      historyRef,
      SongHistoryModel(
        uid: uid,
        songId: song.id,
        title: song.name,
        artist: song.artistName,
        album: song.albumName,
        duration: song.duration,
        playedSeconds: playedSeconds,
        playedAt: playedAt,
        source: 'mobile',
      ).toMap(),
    );

    // 2. users/{uid} — merge (creates doc if first song ever)
    final userRef = _users.doc(uid);
    if (isFirstSongEver) {
      batch.set(userRef, {
        'uid': uid,
        'name': userName,
        'createdAt': FieldValue.serverTimestamp(),
        'lastActive': FieldValue.serverTimestamp(),
        'totalMinutes': minutes,
        'totalSongsPlayed': 1,
      });
    } else {
      batch.set(userRef, {
        'lastActive': FieldValue.serverTimestamp(),
        'totalMinutes': FieldValue.increment(minutes),
        'totalSongsPlayed': FieldValue.increment(1),
      }, SetOptions(merge: true));
    }

    // 3. song_stats/{songId} — merge
    final songStatsRef = _songStats.doc(song.id);
    batch.set(songStatsRef, {
      'title': song.name,
      'artist': song.artistName,
      'plays': FieldValue.increment(1),
      'totalMinutes': FieldValue.increment(minutes),
      // uniqueListeners tracked separately via Set logic in analytics_service
    }, SetOptions(merge: true));

    // 4. artist_stats/{artistName} — merge (name used as doc ID)
    final artistRef = _artistStats.doc(song.artistName);
    batch.set(artistRef, {
      'artistName': song.artistName,
      'plays': FieldValue.increment(1),
      'totalMinutes': FieldValue.increment(minutes),
    }, SetOptions(merge: true));

    // 5. daily_stats/{yyyy-MM-dd} — merge
    final dailyRef = _dailyStats.doc(dayKey);
    final dailyUpdate = <String, dynamic>{
      'songsPlayed': FieldValue.increment(1),
      'listeningMinutes': FieldValue.increment(minutes),
      'activeUsers': FieldValue.increment(
        1,
      ), // approximation (not deduplicated)
    };
    if (isFirstSongEver) {
      dailyUpdate['newUsers'] = FieldValue.increment(1);
    }
    batch.set(dailyRef, dailyUpdate, SetOptions(merge: true));

    // 6. weekly_stats/{yyyy-WNN} — merge
    final weeklyRef = _weeklyStats.doc(weekKey);
    batch.set(weeklyRef, {
      'songsPlayed': FieldValue.increment(1),
      'listeningMinutes': FieldValue.increment(minutes),
      'activeUsers': FieldValue.increment(1),
    }, SetOptions(merge: true));

    // 7. analytics/overview — merge
    batch.set(_overviewDoc, {
      'songsPlayedToday': FieldValue.increment(1),
      'listeningMinutesToday': FieldValue.increment(minutes),
      'totalSongsPlayed': FieldValue.increment(1),
      'totalListeningMinutes': FieldValue.increment(minutes),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // ─── DASHBOARD STREAMS ──────────────────────────────────────────────────────

  Stream<GlobalAnalyticsModel> watchOverview() {
    return _overviewDoc.snapshots().map(GlobalAnalyticsModel.fromFirestore);
  }

  Stream<List<SongStatsModel>> watchTopSongs({int limit = 50}) {
    return _songStats
        .orderBy('plays', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(SongStatsModel.fromFirestore).toList());
  }

  Stream<List<ArtistStatsModel>> watchTopArtists({int limit = 30}) {
    return _artistStats
        .orderBy('plays', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(ArtistStatsModel.fromFirestore).toList());
  }

  Stream<List<AnalyticsUserModel>> watchUsers() {
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(AnalyticsUserModel.fromFirestore).toList());
  }

  // ─── AGGREGATE COUNT QUERIES (1 read each, no inflation risk) ─────────────

  /// Total users = document count in users/ collection.
  Future<int> getTotalUsers() async {
    final result = await _users.count().get();
    return result.count ?? 0;
  }

  /// Active users today = users where lastActive >= today midnight.
  Future<int> getActiveUsersToday() async {
    final result = await _users
        .where(
          'lastActive',
          isGreaterThanOrEqualTo: AnalyticsDateUtils.startOfTodayTimestamp(),
        )
        .count()
        .get();
    return result.count ?? 0;
  }

  // ─── HISTORICAL STATS FOR CHARTS ────────────────────────────────────────────

  /// Fetches daily_stats documents for the last [days] days.
  Future<List<DailyStatsModel>> getDailyStats({int days = 30}) async {
    final keys = AnalyticsDateUtils.lastNDayKeys(days);
    final docs = await Future.wait(keys.map((k) => _dailyStats.doc(k).get()));
    return docs.asMap().entries.map((e) {
      final doc = e.value;
      return doc.exists
          ? DailyStatsModel.fromFirestore(doc)
          : DailyStatsModel.empty(keys[e.key]);
    }).toList();
  }

  /// Fetches weekly_stats documents for the last [weeks] weeks.
  Future<List<WeeklyStatsModel>> getWeeklyStats({int weeks = 12}) async {
    final keys = AnalyticsDateUtils.lastNWeekKeys(weeks);
    final docs = await Future.wait(keys.map((k) => _weeklyStats.doc(k).get()));
    return docs.asMap().entries.map((e) {
      final doc = e.value;
      return doc.exists
          ? WeeklyStatsModel.fromFirestore(doc)
          : WeeklyStatsModel.empty(keys[e.key]);
    }).toList();
  }

  // ─── REPORTS DATA ────────────────────────────────────────────────────────────

  Future<List<SongStatsModel>> getTopSongsOnce({int limit = 100}) async {
    final snap = await _songStats
        .orderBy('plays', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(SongStatsModel.fromFirestore).toList();
  }

  Future<List<ArtistStatsModel>> getTopArtistsOnce({int limit = 50}) async {
    final snap = await _artistStats
        .orderBy('plays', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(ArtistStatsModel.fromFirestore).toList();
  }

  Future<List<AnalyticsUserModel>> getAllUsersOnce() async {
    final snap = await _users.orderBy('createdAt', descending: false).get();
    return snap.docs.map(AnalyticsUserModel.fromFirestore).toList();
  }
}
