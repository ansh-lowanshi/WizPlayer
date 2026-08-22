import 'package:uuid/uuid.dart';
import 'package:wiz_player/core/storage/local_storage.dart';
import 'package:wiz_player/domain/entities/user_playlist_entity.dart';

/// CRUD service for user-created playlists.
/// Data layout in Hive:
///   `user_playlists_index`  → `List<String>`  (ordered playlist IDs)
///   `user_playlist_<id>`   → `Map<String, dynamic>`  (playlist JSON)
class UserPlaylistService {
  static const _indexKey = 'user_playlists_index';
  static const _prefix = 'user_playlist_';

  final _uuid = const Uuid();

  // ── Read ─────────────────────────────────────────────────────────────────

  List<String> _getIndex() => LocalStorage.getList(_indexKey);

  UserPlaylistEntity? _getPlaylist(String id) {
    final raw = LocalStorage.getMap('$_prefix$id');
    if (raw == null) return null;
    return UserPlaylistEntity.fromMap(raw);
  }

  List<UserPlaylistEntity> getAllPlaylists() {
    return _getIndex()
        .map(_getPlaylist)
        .whereType<UserPlaylistEntity>()
        .toList();
  }

  UserPlaylistEntity? getPlaylistById(String id) => _getPlaylist(id);

  List<String> getSongIds(String playlistId) =>
      _getPlaylist(playlistId)?.songIds ?? [];

  bool isInPlaylist(String playlistId, String songId) =>
      getSongIds(playlistId).contains(songId);

  // ── Write ─────────────────────────────────────────────────────────────────

  UserPlaylistEntity createPlaylist(String name) {
    final playlist = UserPlaylistEntity(
      id: _uuid.v4(),
      name: name.trim(),
      createdAt: DateTime.now(),
      songIds: [],
    );
    final index = _getIndex()..insert(0, playlist.id);
    LocalStorage.saveList(_indexKey, index);
    LocalStorage.saveMap('$_prefix${playlist.id}', playlist.toMap());
    return playlist;
  }

  void deletePlaylist(String id) {
    final index = _getIndex()..remove(id);
    LocalStorage.saveList(_indexKey, index);
    LocalStorage.delete('$_prefix$id');
  }

  void renamePlaylist(String id, String newName) {
    final playlist = _getPlaylist(id);
    if (playlist == null) return;
    final updated = playlist.copyWith(name: newName.trim());
    LocalStorage.saveMap('$_prefix$id', updated.toMap());
  }

  void addSong(String playlistId, String songId) {
    final playlist = _getPlaylist(playlistId);
    if (playlist == null) return;
    if (playlist.songIds.contains(songId)) return; // no duplicates
    final updated = playlist.copyWith(
      songIds: [...playlist.songIds, songId],
    );
    LocalStorage.saveMap('$_prefix$playlistId', updated.toMap());
  }

  void removeSong(String playlistId, String songId) {
    final playlist = _getPlaylist(playlistId);
    if (playlist == null) return;
    final updated = playlist.copyWith(
      songIds: playlist.songIds.where((id) => id != songId).toList(),
    );
    LocalStorage.saveMap('$_prefix$playlistId', updated.toMap());
  }
}
