import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class SongRemoteSource {
  static final String _baseUrl = dotenv.env['MUSIC_API_BASE_URL'] ?? '';

  Future<List<dynamic>> searchSongs(String query, {int? limit}) async {
    final finalLimit = limit ?? 10;
    final uri = Uri.parse(
      '$_baseUrl/api/search/songs?query=$query&limit=$finalLimit',
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch songs');
    }

    final decoded = jsonDecode(response.body);
    return decoded['data']['results'];
  }

  Future<Map<String, dynamic>> searchSongById(String id) async {
    final uri = Uri.parse('$_baseUrl/api/songs/$id');

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch songs');
    }

    final decoded = jsonDecode(response.body);

    return decoded['data'][0];
  }

  Future<Map<String, dynamic>> songSuggestions(String id) async {
    final uri = Uri.parse('$_baseUrl/api/songs/$id/suggestions');
    final response = await http.get(uri);

    if (response.statusCode != 200) {
      return {"success": false, "data": []};
    }

    final decoded = jsonDecode(response.body);

    return {
      "success": decoded["success"] ?? false,
      "data": decoded['data'] ?? [],
    };
  }

  /// Calls the wiz-player backend /recommend endpoint which returns fully-formed
  /// song objects in JioSaavn format, ready to be parsed by SongModel.fromJson.
  Future<List<dynamic>> getRecommendations(
    String songName,
    String artist,
  ) async {
    final String baseUrl = dotenv.env['BACKEND_URL'] ?? '';
    if (baseUrl.isEmpty) return [];

    final String backendUrl =
        baseUrl.endsWith('/recommend') ? baseUrl : '$baseUrl/recommend';

    try {
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'song': songName, 'artist': artist}),
      );

      if (response.statusCode != 200) {
        throw Exception('Recommend API error: ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      final bool success = decoded['success'] as bool? ?? false;
      if (!success) return [];

      return (decoded['data'] as List?) ?? [];
    } catch (_) {
      return [];
    }
  }
}
