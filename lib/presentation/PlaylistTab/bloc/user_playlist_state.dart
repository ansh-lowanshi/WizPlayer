import 'package:wiz_player/domain/entities/user_playlist_entity.dart';

class UserPlaylistState {
  final List<UserPlaylistEntity> playlists;

  const UserPlaylistState({this.playlists = const []});

  UserPlaylistState copyWith({List<UserPlaylistEntity>? playlists}) =>
      UserPlaylistState(playlists: playlists ?? this.playlists);

  bool isInPlaylist(String playlistId, String songId) {
    final pl = playlists.where((p) => p.id == playlistId).firstOrNull;
    return pl?.songIds.contains(songId) ?? false;
  }
}
