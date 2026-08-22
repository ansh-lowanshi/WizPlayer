import 'package:wiz_player/domain/entities/song_entity.dart';

enum SuggestionStatus { idle, loading, loaded }

enum PlayerRepeatMode { off, all, one }

class PlayerState {
  final bool isLoading;
  final SongEntity? song;
  final String? error;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final List<SongEntity> queue;
  final int currentIndex;
  final SuggestionStatus suggestionStatus;
  final bool isShuffle;
  final PlayerRepeatMode repeatMode;

  PlayerState({
    this.isLoading = false,
    this.song,
    this.error,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.queue = const [],
    this.currentIndex = 0,
    this.suggestionStatus = SuggestionStatus.idle,
    this.isShuffle = false,
    this.repeatMode = PlayerRepeatMode.off,
  });

  PlayerState copyWith({
    bool? isLoading,
    SongEntity? song,
    String? error,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    List<SongEntity>? queue,
    int? currentIndex,
    SuggestionStatus? suggestionStatus,
    bool? isShuffle,
    PlayerRepeatMode? repeatMode,
  }) {
    return PlayerState(
      isLoading: isLoading ?? this.isLoading,
      song: song ?? this.song,
      error: error,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      suggestionStatus: suggestionStatus ?? this.suggestionStatus,
      isShuffle: isShuffle ?? this.isShuffle,
      repeatMode: repeatMode ?? this.repeatMode,
    );
  }
}
