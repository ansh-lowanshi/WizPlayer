import 'package:wiz_player/data/model/song_model.dart';
import 'package:wiz_player/data/sources/song_remote_source.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';

/// Implementation of [SongRepository] for fetching song metadata, search, and recommendations.
class SongRepositoryImpl implements SongRepository {
  /// Remote data source providing raw API responses for song queries.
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
  Future<List<SongEntity>> songSuggestions(
      String id, String name, String artist) async {
    try {
      // Try built-in suggestions first
      final response = await remoteSource.songSuggestions(id);
      final bool success = response["success"] ?? false;
      final List data = (response['data'] as List?) ?? [];

      if (success && data.isNotEmpty) {
        return SongModel.fromList(data);
      }

      // Fallback: request AI-based recommendations
      final List<dynamic> aiSongs =
          await remoteSource.getRecommendations(name, artist);
      return SongModel.fromList(aiSongs);
    } catch (_) {
      return [];
    }
  }
}
