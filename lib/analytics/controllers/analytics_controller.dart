import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:wiz_player/analytics/services/analytics_service.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_state.dart'
    as ps;

/// Listens to [PlayerBloc] and triggers analytics writes.
/// Does NOT modify PlayerBloc in any way.
class AnalyticsController {
  AnalyticsController._();
  static final AnalyticsController instance = AnalyticsController._();

  final _svc = AnalyticsService.instance;

  StreamSubscription<ps.PlayerState>? _blocSub;

  SongEntity? _previousSong;
  String? _previousSongId;
  double _accumulatedSeconds = 0.0;
  ps.PlayerState? _lastState;

  /// Call this once from main.dart after PlayerBloc is created.
  void attach(PlayerBloc bloc) {
    // Do nothing on web (dashboard doesn't play music)
    if (kIsWeb) return;

    _blocSub?.cancel();
    _blocSub = bloc.stream.listen(_onStateUpdate);
  }

  void _onStateUpdate(ps.PlayerState newState) {
    final newSongId = newState.song?.id;

    // ─── Detect song change ──────────────────────────────────────────────────
    if (newSongId != _previousSongId) {
      // Flush analytics for the song that just ended / was skipped
      if (_previousSong != null && _accumulatedSeconds > 0) {
        _svc.trackSongCompleted(
          song: _previousSong!,
          playedSeconds: _accumulatedSeconds.toInt(),
        );
      }

      // Reset for new song
      _previousSong = newState.song;
      _previousSongId = newSongId;
      _accumulatedSeconds = 0.0;
      _lastState = null;
    }

    // ─── Accumulate actually-played seconds (delta-based, skip-safe) ─────────
    if (newState.isPlaying &&
        _lastState != null &&
        newState.song != null) {
      final delta = newState.position.inMilliseconds -
          _lastState!.position.inMilliseconds;
      // Sanity: delta between 0 and 2000ms means normal playback (not a seek)
      if (delta > 0 && delta < 2000) {
        _accumulatedSeconds += delta / 1000.0;
      }
    }

    _lastState = newState;
  }

  void dispose() {
    _blocSub?.cancel();
    _blocSub = null;
  }
}
