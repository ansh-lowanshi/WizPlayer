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

class PlayNext extends PlayerEvent {}

class PlayPrevious extends PlayerEvent {}

