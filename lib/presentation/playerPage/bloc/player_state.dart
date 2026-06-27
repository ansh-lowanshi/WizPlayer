import 'package:wiz_player/domain/entities/song_entity.dart';

enum SuggestionStatus { idle, loading, loaded }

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
    );
  }
}
