import 'package:wiz_player/core/storage/local_storage.dart';

class FavoritesSongsService {
  static const key = "favoritesSongs";

  List<String> getSongs() => LocalStorage.getList(key);

  bool isFavorite(String songId) => getSongs().contains(songId);

  void add(String songId) {
    final songs = getSongs();
    if (!songs.contains(songId)) {
      songs.add(songId);
      LocalStorage.saveList(key, songs);
    }
  }

  void remove(String songId) {
    final songs = getSongs();
    songs.remove(songId);
    LocalStorage.saveList(key, songs);
  }

  /// Toggles favourite status. Returns true if song is now a favourite.
  bool toggle(String songId) {
    if (isFavorite(songId)) {
      remove(songId);
      return false;
    } else {
      add(songId);
      return true;
    }
  }
}

