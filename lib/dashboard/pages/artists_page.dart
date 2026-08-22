import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/models/artist_stats_model.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/dashboard/widgets/bar_chart_widget.dart';

class ArtistsPage extends ConsumerWidget {
  const ArtistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artistsAsync = ref.watch(topArtistsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Artists',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFamily: 'Bitter',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ranked by total plays — updates in real-time',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontFamily: 'Bitter',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),

          // Chart — top 10
          artistsAsync.when(
            data: (artists) {
              final top10 = artists.take(10).toList();
              return Container(
                height: 240,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white.withValues(alpha: 0.04),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: DashboardBarChart(
                  labels: top10.map((a) => a.artistName).toList(),
                  values: top10.map((a) => a.plays.toDouble()).toList(),
                  barColor: AppColors.cream,
                  unit: 'plays',
                ),
              );
            },
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Text('$e', style: const TextStyle(color: AppColors.pink)),
          ),

          const SizedBox(height: 28),

          artistsAsync.when(
            data: (artists) => _ArtistsTable(artists: artists),
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Text('$e', style: const TextStyle(color: AppColors.pink)),
          ),
        ],
      ),
    );
  }
}

class _ArtistsTable extends StatelessWidget {
  final List<ArtistStatsModel> artists;
  const _ArtistsTable({required this.artists});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          _header(),
          const Divider(color: Colors.white12, height: 1),
          ...artists.asMap().entries.map((e) {
            final rank = e.key + 1;
            final artist = e.value;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          rank.toString(),
                          style: TextStyle(
                            color: rank <= 3
                                ? AppColors.cream
                                : Colors.white.withValues(alpha: 0.3),
                            fontFamily: 'Bitter',
                            fontWeight: FontWeight.w700,
                            fontSize: rank <= 3 ? 15 : 13,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          artist.artistName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Bitter',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Text(
                          _fmt(artist.plays),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontFamily: 'Bitter',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          _fmt(artist.uniqueListeners),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontFamily: 'Bitter',
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          '${artist.totalMinutes.toStringAsFixed(0)} min',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontFamily: 'Bitter',
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (rank < artists.length)
                  const Divider(color: Colors.white12, height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(width: 36, child: _h('#')),
          Expanded(flex: 3, child: _h('Artist')),
          SizedBox(width: 80, child: _h('Plays')),
          SizedBox(width: 90, child: _h('Listeners')),
          SizedBox(width: 90, child: _h('Minutes')),
        ],
      ),
    );
  }

  Widget _h(String t) => Text(
        t.toUpperCase(),
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontFamily: 'Bitter',
          fontWeight: FontWeight.w600,
          fontSize: 10,
          letterSpacing: 1,
        ),
      );

  String _fmt(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}
