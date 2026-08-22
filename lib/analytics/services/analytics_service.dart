import 'package:hive/hive.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';
import 'package:wiz_player/analytics/services/access_code_service.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';

/// Orchestrates analytics business logic.
/// All methods return `Future<void>` and silently swallow errors
/// so analytics never crashes the music player.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  static const String _boxName = 'app_storage';
  static const String _keyFirstSongDone = 'analytics_first_song_done';

  final _repo = AnalyticsRepository.instance;
  final _accessSvc = AccessCodeService.instance;

  // ─── PLAYBACK THRESHOLD GATE ───────────────────────────────────────────────

  /// Call this when a song finishes (or user moves to next song).
  ///
  /// Analytics are only recorded if the user listened to at least:
  ///   - 30 seconds, OR
  ///   - 50% of the song's total duration
  ///
  /// User document is created lazily on the FIRST qualifying song play —
  /// never on code redemption — so debug code generation does NOT inflate
  /// the user count.
  Future<void> trackSongCompleted({
    required SongEntity song,
    required int playedSeconds,
  }) async {
    try {
      final uid = _accessSvc.getUid();
      if (uid == null) return; // app not unlocked yet

      // ─── Threshold check ──────────────────────────────────────────────────
      final threshold30s = playedSeconds >= 30;
      final threshold50pct =
          song.duration > 0 && playedSeconds >= (song.duration * 0.5);
      if (!threshold30s && !threshold50pct) return;

      final minutes = playedSeconds / 60.0;
      final now = DateTime.now();

      // ─── First-song check ─────────────────────────────────────────────────
      // Is this the user's very first tracked song ever?
      // We track this in Hive so we only create the Firestore user doc once.
      final box = Hive.box(_boxName);
      final firstSongDone = box.get(_keyFirstSongDone) as bool? ?? false;
      final isFirstSong = !firstSongDone;

      // ─── Batch write all 7 collections in one Firestore round-trip ────────
      await _repo.batchWriteAnalytics(
        uid: uid,
        song: song,
        playedSeconds: playedSeconds,
        minutes: minutes,
        playedAt: now,
        isFirstSongEver: isFirstSong,
        userName: _accessSvc.getUserName(),
      );

      // Mark that we've created the user doc so we don't create it again
      if (isFirstSong) {
        await box.put(_keyFirstSongDone, true);
      }
    } catch (_) {
      // Never let analytics errors crash the music player
    }
  }
}
