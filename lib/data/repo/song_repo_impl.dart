import 'package:wiz_player/data/model/song_model.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';

import '../../domain/entities/song_entity.dart';
import '../sources/song_remote_source.dart';

class SongRepositoryImpl implements SongRepository {
  final SongRemoteSource remoteSource;

  SongRepositoryImpl(this.remoteSource);

  @override
  Future<List<SongEntity>> searchSongs(String query, {int? limit}) async {
    final results = await remoteSource.searchSongs(query, limit: limit);

    return SongModel.fromList(results);
  }

  @override
  Future<SongEntity> serchSongById(String id) async {
    final results = await remoteSource.searchSongById(id);

    return SongModel.fromJson(results);
  }

  @override
  Future<List<SongEntity>> songSuggestions(String id, String name, String artist) async {
    try {
      // Try JioSaavn's built-in suggestions first
      final response = await remoteSource.songSuggestions(id);
      final bool success = response["success"];
      final List data = response['data'] as List;

      if (success && data.isNotEmpty) {
        return SongModel.fromList(data);
      }

      // Fallback: call the wiz-player AI recommend backend which returns
      // fully-formed song objects — no extra per-song searches needed.
      final List<dynamic> aiSongs = await remoteSource.getRecommendations(name, artist);
      return SongModel.fromList(aiSongs);
    } catch (e, st) {
      return [];
    }
  }
}
