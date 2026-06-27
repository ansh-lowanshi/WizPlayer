import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/core/services/frequent_playes_service.dart';
import 'package:wiz_player/core/services/recently_played_service.dart';
import 'package:wiz_player/core/services/user_stats_service.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_state.dart';
import 'package:just_audio/just_audio.dart' as audio;

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  final SongRepository repository;
  final audio.AudioPlayer _audioPlayer = audio.AudioPlayer();
  List<SongEntity> _queue = [];
  int _currentIndex = 0;
  bool _isFetchingSuggestions = false;
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  final FrequentPlayedService _frequentPlayedService = FrequentPlayedService();
  final UserStatsService _statsService = UserStatsService();
  bool _addedToRecentlyPlayed = false;
  Duration? _lastPosition;

  StreamSubscription? _PlayerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;

  PlayerBloc(this.repository) : super(PlayerState()) {
    on<LoadSong>(_onLoadSong);
    on<PlayPause>(_onPlayPause);
    on<PlayNext>(_onPlayNext);
    on<PlayPrevious>(_onPlayPrevious);
    on<LoadPlaylist>(_LoadPlaylist);
    on<_FetchSuggestions>(_onFetchSuggestions);

    _PlayerStateSub = _audioPlayer.playerStateStream.listen((playerState) {
      _lastPosition = null; // Reset delta tracking on state transitions
      emit(state.copyWith(isPlaying: playerState.playing));

      if (playerState.processingState == audio.ProcessingState.completed) {
        add(PlayNext());
      }
    });

    _positionSub = _audioPlayer.positionStream.listen((position) {
      emit(state.copyWith(position: position));
      
      // Accumulate playback time
      if (_audioPlayer.playing && _lastPosition != null && state.song != null) {
        final delta = position - _lastPosition!;
        if (delta.inMilliseconds > 0 && delta.inMilliseconds < 2000) {
          _statsService.addSecondsPlayed(delta.inMilliseconds / 1000);
        }
      }
      _lastPosition = position;

      final duration = _audioPlayer.duration;
      if (duration != null &&
          state.song != null &&
          position.inSeconds >= duration.inSeconds / 2) {
        if (!_addedToRecentlyPlayed) {
          _recentService.addSong(state.song!.id);
          _frequentPlayedService.incrementPlay(state.song!.id);
          _statsService.incrementSongsPlayed(state.song!);
          _addedToRecentlyPlayed = true;
        }
      }
    });

    _durationSub = _audioPlayer.durationStream.listen((duration) {
      if (duration != null) {
        emit(state.copyWith(duration: duration));
      }
    });
  }

  // ── Threshold: fetch more songs when this many remain in the queue ──────
  static const int _refillThreshold = 4;
  // ── How many new suggestions to request each time ────────────────────────
  static const int _suggestionBatchSize = 10;

  Future<void> _onLoadSong(LoadSong event, Emitter<PlayerState> emit) async {
    emit(state.copyWith(isLoading: true));
    _lastPosition = null; // Reset delta tracking

    try {
      final song = await repository.serchSongById(event.songId);

      _queue.clear();
      _currentIndex = 0;
      _addedToRecentlyPlayed = false;
      _isFetchingSuggestions = false; // reset so the new fetch is never blocked

      _queue.add(song);

      await _audioPlayer.setUrl(song.audioUrl);

      emit(state.copyWith(
        isLoading: false,
        song: song,
        queue: List.unmodifiable(_queue),
        currentIndex: _currentIndex,
      ));

      // Start playback without awaiting — play() resolves only when playback ends,
      // so we must NOT await it here or the suggestions will never be fetched.
      unawaited(_audioPlayer.play());

      // Queue is empty when we open a single song — always fetch suggestions.
      add(_FetchSuggestions(song));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _LoadPlaylist(
    LoadPlaylist event,
    Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    _lastPosition = null; // Reset delta tracking

    try {
      final songs = event.songs;
      final index = event.startIndex;

      _queue = List.from(songs); // mutable copy
      _currentIndex = index;
      _addedToRecentlyPlayed = false;

      final song = _queue[_currentIndex];

      await _audioPlayer.setUrl(song.audioUrl);

      emit(state.copyWith(
        isLoading: false,
        song: song,
        queue: List.unmodifiable(_queue),
        currentIndex: _currentIndex,
      ));

      // Start playback without awaiting (play() blocks until song ends).
      unawaited(_audioPlayer.play());

      // Only refill when the remaining songs in the queue are low (≤ threshold).
      // If more than _refillThreshold songs remain, skip — queue is healthy.
      final remaining = _queue.length - _currentIndex - 1;
      if (remaining <= _refillThreshold) add(_FetchSuggestions(song));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onPlayPause(PlayPause event, Emitter<PlayerState> emit) async {
    _lastPosition = null; // Reset delta tracking
    if (_audioPlayer.playing) {
      await _audioPlayer.pause();
      emit(state.copyWith(isPlaying: false));
    } else {
      unawaited(_audioPlayer.play());
      emit(state.copyWith(isPlaying: true));
    }
  }

  Future<void> _onPlayNext(PlayNext event, Emitter<PlayerState> emit) async {
    final bool atEnd = _currentIndex >= _queue.length - 1;
    _lastPosition = null; // Reset delta tracking
    _addedToRecentlyPlayed = false;

    // If at end and still fetching, wait — don't replay the same song.
    if (atEnd && _isFetchingSuggestions) return;

    if (!atEnd) {
      _currentIndex++;
    } else {
      // At the very end with nothing fetching — try to fetch inline.
      await _addSuggestions(_queue[_currentIndex], emit);
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
      } else {
        // Still nothing new — stay put.
        return;
      }
    }

    await _audioPlayer.setUrl(_queue[_currentIndex].audioUrl);
    emit(state.copyWith(
      song: _queue[_currentIndex],
      queue: List.unmodifiable(_queue),
      currentIndex: _currentIndex,
    ));
    // Don't await play() — it resolves only when the song ends.
    unawaited(_audioPlayer.play());

    // Auto-refill: when remaining songs drop to the threshold, prefetch more.
    final int remaining = _queue.length - _currentIndex - 1;
    if (remaining <= _refillThreshold && !_isFetchingSuggestions) {
      add(_FetchSuggestions(_queue[_currentIndex]));
    }

    _manageQueueCleanup();
  }

  Future<void> _onPlayPrevious(
    PlayPrevious event,
    Emitter<PlayerState> emit,
  ) async {
    _lastPosition = null; // Reset delta tracking
    _addedToRecentlyPlayed = false;
    if (_currentIndex > 0) {
      _currentIndex--;
      await _audioPlayer.setUrl(_queue[_currentIndex].audioUrl);
      emit(state.copyWith(
        song: _queue[_currentIndex],
        queue: List.unmodifiable(_queue),
        currentIndex: _currentIndex,
      ));
      unawaited(_audioPlayer.play());
    }
  }

  Future<void> seek(Duration position) async {
    _lastPosition = null; // Reset delta tracking
    await _audioPlayer.seek(position);
  }

  @override
  Future<void> close() {
    _audioPlayer.dispose();
    return super.close();
  }

  Future<void> _addSuggestions(SongEntity song, Emitter<PlayerState> emit) async {
    if (_queue.length >= 50) return;
    if (_isFetchingSuggestions) return;

    _isFetchingSuggestions = true;
    emit(state.copyWith(suggestionStatus: SuggestionStatus.loading));

    try {
      final suggestions = await repository.songSuggestions(
        song.id,
        song.name,
        song.artistName,
      );

      final existingIds = _queue.map((e) => e.id).toSet();
      final filtered = suggestions
          .where((s) => !existingIds.contains(s.id))
          .toList();

      _queue.addAll(filtered);

      emit(state.copyWith(
        queue: List.unmodifiable(_queue),
        suggestionStatus: SuggestionStatus.loaded,
      ));
    } catch (e, st) {
      emit(state.copyWith(suggestionStatus: SuggestionStatus.idle));
    } finally {
      _isFetchingSuggestions = false;
    }
  }

  /// Handles background suggestion prefetching dispatched via the event bus.
  Future<void> _onFetchSuggestions(
    _FetchSuggestions event,
    Emitter<PlayerState> emit,
  ) async {
    await _addSuggestions(event.song, emit);
  }

  void _manageQueueCleanup() {
    if (_currentIndex > 30 && _queue.length > 50) {
      const removeCount = 20;
      _queue.removeRange(0, removeCount);
      _currentIndex -= removeCount;
    }
  }
}

/// Internal event — defined in the same file so Dart's private visibility works.
class _FetchSuggestions extends PlayerEvent {
  final SongEntity song;
  _FetchSuggestions(this.song);
}

