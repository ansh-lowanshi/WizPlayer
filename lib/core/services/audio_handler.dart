import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart' as audio;

/// The single [AudioHandler] instance for the whole app.
///
/// [AudioService.init] instantiates this once and keeps it alive as a
/// foreground service on Android and a background task on iOS.
/// OS interactions (notification buttons, lock-screen controls, headset
/// buttons) arrive as method calls on this object.
///
/// How earbud taps work on Android:
///   HEADSETHOOK (single-button earbuds) → Android MediaSession →
///   togglePlayPause() (1 tap) / skipToNext() (2 taps) / skipToPrevious (3+)
///   Dedicated media keys (some BT earbuds) → skipToNext / skipToPrevious
class WizAudioHandler extends BaseAudioHandler with SeekHandler {
  final audio.AudioPlayer _player = audio.AudioPlayer();

  // Stream that forwards OS-triggered skip events to [PlayerBloc].
  final StreamController<String> _customEventCtrl =
      StreamController<String>.broadcast();

  // ── Expose the underlying player so PlayerBloc can subscribe to streams ──
  audio.AudioPlayer get player => _player;

  /// Listen here to receive `'skipToNext'` and `'skipToPrevious'` strings
  /// whenever the OS fires those actions (lock screen, headset, notification).
  Stream<String> get customEventStream => _customEventCtrl.stream;

  WizAudioHandler() {
    // Forward just_audio state → audio_service PlaybackState so the OS
    // notification and lock-screen controls always reflect reality.
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);
  }

  // ─────────────────────────── Public helpers ──────────────────────────────

  /// Load a URL and start playing it, broadcasting the [MediaItem] so the
  /// notification shows the correct title / artist / artwork.
  Future<void> playFromUrl({
    required String url,
    required String title,
    required String artist,
    required String artUri,
    required String id,
  }) async {
    final item = MediaItem(
      id: id,
      title: title,
      artist: artist,
      artUri: Uri.parse(artUri),
    );
    mediaItem.add(item);
    await _player.setUrl(url);
    _player.play(); // intentionally not awaited (play() blocks until done)
  }

  // ─────────────────────── AudioHandler overrides ──────────────────────────

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  /// Called when the user taps "next" on the notification / lock screen /
  /// headset — forward as a custom event so [PlayerBloc] can react.
  @override
  Future<void> skipToNext() async {
    _customEventCtrl.add('skipToNext');
  }

  /// Called when the user taps "previous" on the notification / lock screen /
  /// headset — forward as a custom event so [PlayerBloc] can react.
  @override
  Future<void> skipToPrevious() async {
    _customEventCtrl.add('skipToPrevious');
  }

  /// Handles play/pause toggle — called by Android when the user presses the
  /// HEADSETHOOK (single-button earbuds, Bluetooth remotes, etc.) once.
  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        // Single tap: toggle play / pause.
        _player.playing ? await _player.pause() : await _player.play();
      case MediaButton.next:
        _customEventCtrl.add('skipToNext');
      case MediaButton.previous:
        _customEventCtrl.add('skipToPrevious');
    }
  }

  static const favoriteControl = MediaControl(
    androidIcon: 'drawable/ic_favorite',
    label: 'Favorite',
    action: MediaAction.setRating,
  );

  @override
  Future<void> setRating(Rating rating, [Map<String, dynamic>? extras]) async {
    _customEventCtrl.add('toggleFavorite');
  }

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'toggleFavorite') {
      _customEventCtrl.add('toggleFavorite');
    }
  }

  // ──────────────────────── State transformation ───────────────────────────

  /// Maps a just_audio [PlaybackEvent] to an audio_service [PlaybackState].
  PlaybackState _transformEvent(audio.PlaybackEvent event) {
    final processingState = {
      audio.ProcessingState.idle: AudioProcessingState.idle,
      audio.ProcessingState.loading: AudioProcessingState.loading,
      audio.ProcessingState.buffering: AudioProcessingState.buffering,
      audio.ProcessingState.ready: AudioProcessingState.ready,
      audio.ProcessingState.completed: AudioProcessingState.completed,
    }[_player.processingState]!;

    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        _player.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
        favoriteControl,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.setRating,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: processingState,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
    );
  }

  /// Dispose resources when the service is stopped.
  Future<void> dispose() async {
    await _customEventCtrl.close();
    await _player.dispose();
  }
}
