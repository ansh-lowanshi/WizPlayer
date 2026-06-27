abstract class UserPlaylistEvent {
  const UserPlaylistEvent();
}

class LoadUserPlaylists extends UserPlaylistEvent {
  const LoadUserPlaylists();
}

class CreateUserPlaylist extends UserPlaylistEvent {
  final String name;
  const CreateUserPlaylist(this.name);
}

class DeleteUserPlaylist extends UserPlaylistEvent {
  final String playlistId;
  const DeleteUserPlaylist(this.playlistId);
}

class RenameUserPlaylist extends UserPlaylistEvent {
  final String playlistId;
  final String newName;
  const RenameUserPlaylist(this.playlistId, this.newName);
}

class AddSongToPlaylist extends UserPlaylistEvent {
  final String playlistId;
  final String songId;
  const AddSongToPlaylist(this.playlistId, this.songId);
}

class RemoveSongFromPlaylist extends UserPlaylistEvent {
  final String playlistId;
  final String songId;
  const RemoveSongFromPlaylist(this.playlistId, this.songId);
}
