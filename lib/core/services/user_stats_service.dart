import 'dart:io';
import 'dart:math';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';

class UserStatsService {
  static const String boxName = 'app_storage';
  static final _box = Hive.box(boxName);

  static const String _keyUserName = 'user_name';
  static const String _keyAvatarIndex = 'user_avatar_index';
  static const String _keyTotalSongs = 'total_songs_played';
  static const String _keyTotalSeconds = 'total_seconds_played';
  static const String _keyDailyStats = 'daily_stats';
  static const String _keyArtistPlays = 'artist_plays';
  static const String _keyLanguagePlays = 'language_plays';
  static const String _keyStreakLastDate = 'streak_last_played_date';
  static const String _keyStreakCount = 'streak_count';

  static const List<String> _adjectives = [
    'Acoustic', 'Cosmic', 'Electric', 'Golden', 'Neon', 'Velvet', 'Retro', 'Mystic', 'Silent', 'Echoing',
    'Vibrant', 'Harmonic', 'Lyrical', 'Melodic', 'Groovy', 'Chill', 'Dreamy', 'Funky', 'Infinite', 'Symphonic'
  ];

  static const List<String> _nouns = [
    'Beats', 'Melody', 'Echo', 'Wave', 'Groove', 'Riff', 'Rhythm', 'Chord', 'Symphony', 'Vibe',
    'Notes', 'Sound', 'Tune', 'Audios', 'Tracks', 'Cadence', 'Tempo', 'Sonnet', 'Harmonizer', 'Panda'
  ];

  void initProfile() {
    if (!_box.containsKey(_keyUserName)) {
      final rand = Random();
      final adj = _adjectives[rand.nextInt(_adjectives.length)];
      final noun = _nouns[rand.nextInt(_nouns.length)];
      final num = rand.nextInt(900) + 100;
      _box.put(_keyUserName, '$adj$noun$num');
    }
    if (!_box.containsKey(_keyAvatarIndex)) {
      final rand = Random();
      _box.put(_keyAvatarIndex, rand.nextInt(8));
    }
  }

  String getUserName() {
    initProfile();
    return _box.get(_keyUserName) ?? 'WizListener';
  }

  void updateUserName(String newName) {
    _box.put(_keyUserName, newName.trim());
  }

  int getAvatarIndex() {
    initProfile();
    return _box.get(_keyAvatarIndex) ?? 0;
  }

  void updateAvatarIndex(int index) {
    _box.put(_keyAvatarIndex, index);
  }

  int getTotalSongsPlayed() => _box.get(_keyTotalSongs) ?? 0;
  
  double getTotalSecondsPlayed() {
    final val = _box.get(_keyTotalSeconds);
    if (val == null) return 0.0;
    return (val as num).toDouble();
  }
  
  int getStreakCount() => _box.get(_keyStreakCount) ?? 0;

  Map<String, int> getArtistPlays() {
    final raw = _box.get(_keyArtistPlays);
    if (raw == null) return {};
    return Map<String, int>.from(raw);
  }

  Map<String, int> getLanguagePlays() {
    final raw = _box.get(_keyLanguagePlays);
    if (raw == null) return {};
    return Map<String, int>.from(raw);
  }

  Map<String, Map<String, dynamic>> getDailyStats() {
    final raw = _box.get(_keyDailyStats);
    if (raw == null) return {};
    final Map<String, Map<String, dynamic>> result = {};
    (raw as Map).forEach((key, value) {
      if (value is Map) {
        result[key.toString()] = Map<String, dynamic>.from(value);
      }
    });
    return result;
  }

  void incrementSongsPlayed(SongEntity song) {
    // 1. Total songs count
    final totalSongs = getTotalSongsPlayed() + 1;
    _box.put(_keyTotalSongs, totalSongs);

    // 2. Daily stats
    final todayStr = _getTodayDateString();
    final daily = getDailyStats();
    if (!daily.containsKey(todayStr)) {
      daily[todayStr] = {'songs': 0, 'seconds': 0.0};
    }
    final todaySongs = (daily[todayStr]!['songs'] ?? 0) + 1;
    daily[todayStr]!['songs'] = todaySongs;
    _box.put(_keyDailyStats, daily);

    // 3. Artist plays
    final artists = getArtistPlays();
    artists[song.artistName] = (artists[song.artistName] ?? 0) + 1;
    _box.put(_keyArtistPlays, artists);

    // 4. Language plays
    final languages = getLanguagePlays();
    if (song.language.isNotEmpty) {
      languages[song.language] = (languages[song.language] ?? 0) + 1;
      _box.put(_keyLanguagePlays, languages);
    }

    // 5. Streak
    _updateStreak();
  }

  void addSecondsPlayed(double seconds) {
    if (seconds <= 0) return;
    
    // 1. Total seconds
    final totalSec = getTotalSecondsPlayed() + seconds;
    _box.put(_keyTotalSeconds, totalSec);

    // 2. Daily stats
    final todayStr = _getTodayDateString();
    final daily = getDailyStats();
    if (!daily.containsKey(todayStr)) {
      daily[todayStr] = {'songs': 0, 'seconds': 0.0};
    }
    final todaySec = ((daily[todayStr]!['seconds'] ?? 0.0) as num).toDouble() + seconds;
    daily[todayStr]!['seconds'] = todaySec;
    _box.put(_keyDailyStats, daily);
  }

  String _getTodayDateString() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  void _updateStreak() {
    final todayStr = _getTodayDateString();
    final lastDate = _box.get(_keyStreakLastDate) as String?;
    final currentStreak = getStreakCount();

    if (lastDate == null) {
      _box.put(_keyStreakCount, 1);
      _box.put(_keyStreakLastDate, todayStr);
    } else if (lastDate != todayStr) {
      try {
        final today = DateTime.now();
        final lastDateParsed = DateTime.parse(lastDate);
        // Clear time components for pure date comparison
        final todayDate = DateTime(today.year, today.month, today.day);
        final lastDateOnly = DateTime(lastDateParsed.year, lastDateParsed.month, lastDateParsed.day);
        final diff = todayDate.difference(lastDateOnly).inDays;

        if (diff == 1) {
          _box.put(_keyStreakCount, currentStreak + 1);
        } else if (diff > 1) {
          _box.put(_keyStreakCount, 1);
        }
        _box.put(_keyStreakLastDate, todayStr);
      } catch (_) {
        _box.put(_keyStreakCount, 1);
        _box.put(_keyStreakLastDate, todayStr);
      }
    }
  }

  // Calculate size in MB
  Future<double> getAppStorageSizeMB() async {
    try {
      double totalSize = 0;
      
      final docDir = await getApplicationDocumentsDirectory();
      totalSize += await _getDirSize(docDir);

      final tempDir = await getTemporaryDirectory();
      totalSize += await _getDirSize(tempDir);

      try {
        final supportDir = await getApplicationSupportDirectory();
        totalSize += await _getDirSize(supportDir);
      } catch (_) {}

      return totalSize / (1024 * 1024);
    } catch (e) {
      return 0.0;
    }
  }

  Future<int> _getDirSize(Directory dir) async {
    int size = 0;
    try {
      if (await dir.exists()) {
        await for (final file in dir.list(recursive: true, followLinks: false)) {
          if (file is File) {
            size += await file.length();
          }
        }
      }
    } catch (_) {}
    return size;
  }

  // Clear cache/temp directory
  Future<void> clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        final entities = tempDir.listSync(recursive: true);
        for (final entity in entities) {
          try {
            if (entity is File) {
              await entity.delete();
            } else if (entity is Directory) {
              await entity.delete(recursive: true);
            }
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}
