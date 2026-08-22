import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/core/services/audio_handler.dart';
import 'package:wiz_player/core/services/frequent_playes_service.dart';
import 'package:wiz_player/core/services/recently_played_service.dart';
import 'package:wiz_player/core/services/user_stats_service.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_state.dart';
import 'package:just_audio/just_audio.dart' as audio;
import 'package:wiz_player/core/utils/text_utils.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_bloc.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_event.dart';

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  final SongRepository repository;

  /// The [WizAudioHandler] drives actual audio output AND the OS notification /
  /// lock-screen controls.  PlayerBloc owns all queue / UI logic; it delegates
  /// every low-level audio call to the handler.
  final WizAudioHandler _handler;

  List<SongEntity> _queue = [];
  int _currentIndex = 0;
  bool _isFetchingSuggestions = false;
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  final FrequentPlayedService _frequentPlayedService = FrequentPlayedService();
  final UserStatsService _statsService = UserStatsService();
  bool _addedToRecentlyPlayed = false;
  Duration? _lastPosition;

  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _skipNextSub;
  StreamSubscription? _skipPrevSub;
  StreamSubscription? _toggleFavSub;

  final FavoritesBloc? favoritesBloc;

  PlayerBloc(this.repository, this._handler, {this.favoritesBloc}) : super(PlayerState()) {
    on<LoadSong>(_onLoadSong);
    on<PlayPause>(_onPlayPause);
    on<PlayNext>(_onPlayNext);
    on<PlayPrevious>(_onPlayPrevious);
    on<LoadPlaylist>(_onLoadPlaylist);
    on<RemoveFromQueue>(_onRemoveFromQueue);
    on<PlayNextInQueue>(_onPlayNextInQueue);
    on<MoveQueueItemUp>(_onMoveQueueItemUp);
    on<MoveQueueItemDown>(_onMoveQueueItemDown);
    on<ToggleShuffle>(_onToggleShuffle);
    on<ToggleRepeat>(_onToggleRepeat);
    on<_FetchSuggestions>(_onFetchSuggestions);
    on<_PlayerStateChanged>((event, emit) => emit(state.copyWith(isPlaying: event.isPlaying)));
    on<_PositionChanged>((event, emit) => emit(state.copyWith(position: event.position)));
    on<_DurationChanged>((event, emit) => emit(state.copyWith(duration: event.duration)));

    final player = _handler.player;

    // ── Mirror just_audio state → BLoC state ──────────────────────────────
    _playerStateSub = player.playerStateStream.listen((playerState) {
      _lastPosition = null;
      add(_PlayerStateChanged(playerState.playing));

      if (playerState.processingState == audio.ProcessingState.completed) {
        add(PlayNext(isAutoCompletion: true));
      }
    });

    _positionSub = player.positionStream.listen((position) {
      add(_PositionChanged(position));

      // Accumulate playback time
      if (player.playing && _lastPosition != null && state.song != null) {
        final delta = position - _lastPosition!;
        if (delta.inMilliseconds > 0 && delta.inMilliseconds < 2000) {
          _statsService.addSecondsPlayed(delta.inMilliseconds / 1000);
        }
      }
      _lastPosition = position;

      final duration = player.duration;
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

    _durationSub = player.durationStream.listen((duration) {
      if (duration != null) {
        add(_DurationChanged(duration));
      }
    });

    // ── React to lock-screen / notification / headset skip buttons ─────────
    // WizAudioHandler.skipToNext / skipToPrevious post a string onto
    // customEventStream; we translate those into BLoC events here.
    _skipNextSub = _handler.customEventStream
        .where((e) => e == 'skipToNext')
        .listen((_) => add(PlayNext()));
    _skipPrevSub = _handler.customEventStream
        .where((e) => e == 'skipToPrevious')
        .listen((_) => add(PlayPrevious()));

    _toggleFavSub = _handler.customEventStream
        .where((e) => e == 'toggleFavorite')
        .listen((_) {
      final currentSongId = state.song?.id;
      if (currentSongId != null && favoritesBloc != null) {
        favoritesBloc!.add(ToggleFavorite(currentSongId));
      }
    });
  }

  // ── Threshold: fetch more songs when this many remain in the queue ──────
  static const int _refillThreshold = 4;

  Future<void> _onLoadSong(LoadSong event, Emitter<PlayerState> emit) async {
    emit(state.copyWith(isLoading: true));
    _lastPosition = null;

    try {
      final song = await repository.serchSongById(event.songId);

      _queue.clear();
      _currentIndex = 0;
      _addedToRecentlyPlayed = false;
      _isFetchingSuggestions = false;

      _queue.add(song);

      await _handler.playFromUrl(
        url: song.audioUrl,
        title: TextUtils.cleanString(song.name),
        artist: TextUtils.cleanString(song.artistName),
        artUri: song.imageUrl,
        id: song.id,
      );

      emit(state.copyWith(
        isLoading: false,
        song: song,
        queue: List.unmodifiable(_queue),
        currentIndex: _currentIndex,
      ));

      add(_FetchSuggestions(song));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onLoadPlaylist(
    LoadPlaylist event,
    Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    _lastPosition = null;

    try {
      final songs = event.songs;
      final index = event.startIndex;

      _queue = List.from(songs);
      _currentIndex = index;
      _addedToRecentlyPlayed = false;

      final song = _queue[_currentIndex];

      await _handler.playFromUrl(
        url: song.audioUrl,
        title: TextUtils.cleanString(song.name),
        artist: TextUtils.cleanString(song.artistName),
        artUri: song.imageUrl,
        id: song.id,
      );

      emit(state.copyWith(
        isLoading: false,
        song: song,
        queue: List.unmodifiable(_queue),
        currentIndex: _currentIndex,
      ));

      final remaining = _queue.length - _currentIndex - 1;
      if (remaining <= _refillThreshold) add(_FetchSuggestions(song));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onPlayPause(PlayPause event, Emitter<PlayerState> emit) async {
    _lastPosition = null;
    if (_handler.player.playing) {
      await _handler.pause();
      emit(state.copyWith(isPlaying: false));
    } else {
      _handler.play(); // unawaited intentionally
      emit(state.copyWith(isPlaying: true));
    }
  }

  Future<void> _onPlayNext(PlayNext event, Emitter<PlayerState> emit) async {
    if (_queue.isEmpty) return;

    if (event.isAutoCompletion && state.repeatMode == PlayerRepeatMode.one) {
      await _handler.seek(Duration.zero);
      _handler.play();
      emit(state.copyWith(
        position: Duration.zero,
        isPlaying: true,
      ));
      return;
    }

    final bool atEnd = _currentIndex >= _queue.length - 1;
    _lastPosition = null;
    _addedToRecentlyPlayed = false;

    if (!atEnd) {
      _currentIndex++;
    } else if (state.repeatMode == PlayerRepeatMode.all && _queue.isNotEmpty) {
      _currentIndex = 0;
    } else {
      await _addSuggestions(_queue[_currentIndex], emit);
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
      } else {
        return;
      }
    }

    final song = _queue[_currentIndex];
    await _handler.playFromUrl(
      url: song.audioUrl,
      title: TextUtils.cleanString(song.name),
      artist: TextUtils.cleanString(song.artistName),
      artUri: song.imageUrl,
      id: song.id,
    );
    emit(state.copyWith(
      song: song,
      queue: List.unmodifiable(_queue),
      currentIndex: _currentIndex,
    ));

    final int remaining = _queue.length - _currentIndex - 1;
    if (remaining <= _refillThreshold && !_isFetchingSuggestions) {
      add(_FetchSuggestions(song));
    }

    _manageQueueCleanup();
  }

  Future<void> _onPlayPrevious(
    PlayPrevious event,
    Emitter<PlayerState> emit,
  ) async {
    if (_queue.isEmpty) return;
    _lastPosition = null;
    _addedToRecentlyPlayed = false;

    if (_currentIndex > 0) {
      _currentIndex--;
    } else if (state.repeatMode == PlayerRepeatMode.all && _queue.isNotEmpty) {
      _currentIndex = _queue.length - 1;
    } else {
      await _handler.seek(Duration.zero);
      return;
    }

    final song = _queue[_currentIndex];
    await _handler.playFromUrl(
      url: song.audioUrl,
      title: TextUtils.cleanString(song.name),
      artist: TextUtils.cleanString(song.artistName),
      artUri: song.imageUrl,
      id: song.id,
    );
    emit(state.copyWith(
      song: song,
      queue: List.unmodifiable(_queue),
      currentIndex: _currentIndex,
    ));
  }

  void _onToggleShuffle(ToggleShuffle event, Emitter<PlayerState> emit) {
    final nextShuffle = !state.isShuffle;
    if (nextShuffle && _queue.length > _currentIndex + 1) {
      final played = _queue.sublist(0, _currentIndex + 1);
      final upcoming = _queue.sublist(_currentIndex + 1)..shuffle();
      _queue = [...played, ...upcoming];
    }
    emit(state.copyWith(
      isShuffle: nextShuffle,
      queue: List.unmodifiable(_queue),
    ));
  }

  void _onToggleRepeat(ToggleRepeat event, Emitter<PlayerState> emit) {
    final nextRepeat = switch (state.repeatMode) {
      PlayerRepeatMode.off => PlayerRepeatMode.all,
      PlayerRepeatMode.all => PlayerRepeatMode.one,
      PlayerRepeatMode.one => PlayerRepeatMode.off,
    };
    emit(state.copyWith(repeatMode: nextRepeat));
  }

  void _onRemoveFromQueue(RemoveFromQueue event, Emitter<PlayerState> emit) {
    if (event.index > _currentIndex && event.index < _queue.length) {
      _queue.removeAt(event.index);
      emit(state.copyWith(queue: List.unmodifiable(_queue)));
    }
  }

  void _onPlayNextInQueue(PlayNextInQueue event, Emitter<PlayerState> emit) {
    final targetIndex = _currentIndex + 1;
    if (event.index > targetIndex && event.index < _queue.length) {
      final item = _queue.removeAt(event.index);
      _queue.insert(targetIndex, item);
      emit(state.copyWith(queue: List.unmodifiable(_queue)));
    }
  }

  void _onMoveQueueItemUp(MoveQueueItemUp event, Emitter<PlayerState> emit) {
    final minIndex = _currentIndex + 1;
    if (event.index > minIndex && event.index < _queue.length) {
      final item = _queue.removeAt(event.index);
      _queue.insert(event.index - 1, item);
      emit(state.copyWith(queue: List.unmodifiable(_queue)));
    }
  }

  void _onMoveQueueItemDown(MoveQueueItemDown event, Emitter<PlayerState> emit) {
    if (event.index >= _currentIndex + 1 && event.index < _queue.length - 1) {
      final item = _queue.removeAt(event.index);
      _queue.insert(event.index + 1, item);
      emit(state.copyWith(queue: List.unmodifiable(_queue)));
    }
  }

  Future<void> seek(Duration position) async {
    _lastPosition = null;
    await _handler.seek(position);
  }

  @override
  Future<void> close() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _skipNextSub?.cancel();
    _skipPrevSub?.cancel();
    _toggleFavSub?.cancel();
    _handler.stop();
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
    } catch (e) {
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

class _PlayerStateChanged extends PlayerEvent {
  final bool isPlaying;
  _PlayerStateChanged(this.isPlaying);
}

class _PositionChanged extends PlayerEvent {
  final Duration position;
  _PositionChanged(this.position);
}

class _DurationChanged extends PlayerEvent {
  final Duration duration;
  _DurationChanged(this.duration);
}
