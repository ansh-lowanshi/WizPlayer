import 'package:wiz_player/domain/entities/song_entity.dart';

abstract class PlayerEvent {}

class LoadSong extends PlayerEvent {
  final String songId;

  LoadSong(this.songId);
}

class LoadPlaylist extends PlayerEvent {
  final List<SongEntity> songs;
  final int startIndex;

  LoadPlaylist(this.songs, {this.startIndex = 0});
}

class PlayPause extends PlayerEvent {}

class PlayNext extends PlayerEvent {
  final bool isAutoCompletion;
  PlayNext({this.isAutoCompletion = false});
}

class PlayPrevious extends PlayerEvent {}

class RemoveFromQueue extends PlayerEvent {
  final int index;
  RemoveFromQueue(this.index);
}

class PlayNextInQueue extends PlayerEvent {
  final int index;
  PlayNextInQueue(this.index);
}

class MoveQueueItemUp extends PlayerEvent {
  final int index;
  MoveQueueItemUp(this.index);
}

class MoveQueueItemDown extends PlayerEvent {
  final int index;
  MoveQueueItemDown(this.index);
}

class ToggleShuffle extends PlayerEvent {}

class ToggleRepeat extends PlayerEvent {}

