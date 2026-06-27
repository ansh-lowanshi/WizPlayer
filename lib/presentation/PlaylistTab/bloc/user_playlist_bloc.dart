import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/core/services/user_playlist_service.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_event.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_state.dart';

class UserPlaylistBloc extends Bloc<UserPlaylistEvent, UserPlaylistState> {
  final UserPlaylistService _service = UserPlaylistService();

  UserPlaylistBloc() : super(const UserPlaylistState()) {
    on<LoadUserPlaylists>(_onLoad);
    on<CreateUserPlaylist>(_onCreate);
    on<DeleteUserPlaylist>(_onDelete);
    on<RenameUserPlaylist>(_onRename);
    on<AddSongToPlaylist>(_onAddSong);
    on<RemoveSongFromPlaylist>(_onRemoveSong);

    // Load on creation
    add(const LoadUserPlaylists());
  }

  void _onLoad(LoadUserPlaylists event, Emitter<UserPlaylistState> emit) {
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }

  void _onCreate(CreateUserPlaylist event, Emitter<UserPlaylistState> emit) {
    if (event.name.trim().isEmpty) return;
    _service.createPlaylist(event.name);
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }

  void _onDelete(DeleteUserPlaylist event, Emitter<UserPlaylistState> emit) {
    _service.deletePlaylist(event.playlistId);
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }

  void _onRename(RenameUserPlaylist event, Emitter<UserPlaylistState> emit) {
    _service.renamePlaylist(event.playlistId, event.newName);
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }

  void _onAddSong(AddSongToPlaylist event, Emitter<UserPlaylistState> emit) {
    _service.addSong(event.playlistId, event.songId);
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }

  void _onRemoveSong(
    RemoveSongFromPlaylist event,
    Emitter<UserPlaylistState> emit,
  ) {
    _service.removeSong(event.playlistId, event.songId);
    emit(state.copyWith(playlists: _service.getAllPlaylists()));
  }
}
