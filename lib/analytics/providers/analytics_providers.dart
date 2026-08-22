import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/models/access_code_model.dart';
import 'package:wiz_player/analytics/models/analytics_user_model.dart';
import 'package:wiz_player/analytics/models/artist_stats_model.dart';
import 'package:wiz_player/analytics/models/daily_stats_model.dart';
import 'package:wiz_player/analytics/models/global_analytics_model.dart';
import 'package:wiz_player/analytics/models/song_stats_model.dart';
import 'package:wiz_player/analytics/models/weekly_stats_model.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';

// ─── Singleton providers ──────────────────────────────────────────────────────

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository.instance,
);

// ─── Real-time stream providers (for dashboard) ───────────────────────────────

/// Streams the analytics/overview document in real-time.
final overviewProvider = StreamProvider<GlobalAnalyticsModel>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchOverview();
});

/// Streams the top songs ordered by plays desc (real-time).
final topSongsProvider = StreamProvider<List<SongStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchTopSongs(limit: 50);
});

/// Streams the top artists ordered by plays desc (real-time).
final topArtistsProvider = StreamProvider<List<ArtistStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchTopArtists(limit: 30);
});

/// Streams all user documents ordered by createdAt desc.
final usersProvider = StreamProvider<List<AnalyticsUserModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchUsers();
});


/// Streams all access_codes documents for the dashboard.
final accessCodesProvider = StreamProvider<List<AccessCodeModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchAccessCodes();
});

// ─── Aggregate count providers (user counts — can't be inflated by codes) ─────

/// Total user count — derived from Firestore count() query.
/// 1 read = any number of users. Refreshes when invalidated.
final totalUsersProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(analyticsRepositoryProvider).getTotalUsers();
});

/// Active users today — users whose lastActive >= today midnight.
final activeUsersTodayProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(analyticsRepositoryProvider).getActiveUsersToday();
});

// ─── Historical chart data providers (fetched once per page load) ─────────────

/// Daily stats for the last 30 days (for line/bar charts).
final dailyStatsProvider =
    FutureProvider.autoDispose<List<DailyStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).getDailyStats(days: 30);
});

/// Weekly stats for the last 12 weeks (for bar charts).
final weeklyStatsProvider =
    FutureProvider.autoDispose<List<WeeklyStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).getWeeklyStats(weeks: 12);
});

// ─── Report data providers ────────────────────────────────────────────────────

final topSongsReportProvider =
    FutureProvider.autoDispose<List<SongStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).getTopSongsOnce(limit: 100);
});

final topArtistsReportProvider =
    FutureProvider.autoDispose<List<ArtistStatsModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).getTopArtistsOnce(limit: 50);
});

final allUsersReportProvider =
    FutureProvider.autoDispose<List<AnalyticsUserModel>>((ref) {
  return ref.watch(analyticsRepositoryProvider).getAllUsersOnce();
});
