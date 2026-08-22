import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/models/song_stats_model.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/dashboard/widgets/bar_chart_widget.dart';

class SongsPage extends ConsumerWidget {
  const SongsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(topSongsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Songs',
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
          songsAsync.when(
            data: (songs) {
              final top10 = songs.take(10).toList();
              return Container(
                height: 240,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white.withValues(alpha: 0.04),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: DashboardBarChart(
                  labels: top10.map((s) => s.title).toList(),
                  values: top10.map((s) => s.plays.toDouble()).toList(),
                  barColor: AppColors.pink,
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

          // Full table
          songsAsync.when(
            data: (songs) => _SongsTable(songs: songs),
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

class _SongsTable extends StatelessWidget {
  final List<SongStatsModel> songs;
  const _SongsTable({required this.songs});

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
          ...songs.asMap().entries.map((e) {
            final song = e.value;
            final rank = e.key + 1;
            return Column(
              children: [
                _SongRow(rank: rank, song: song),
                if (rank < songs.length)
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
          const SizedBox(width: 36, child: _HeaderCell('#')),
          const Expanded(flex: 3, child: _HeaderCell('Title')),
          const Expanded(flex: 2, child: _HeaderCell('Artist')),
          const SizedBox(width: 70, child: _HeaderCell('Plays')),
          const SizedBox(width: 70, child: _HeaderCell('Listeners')),
          const SizedBox(width: 80, child: _HeaderCell('Minutes')),
        ],
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  final int rank;
  final SongStatsModel song;
  const _SongRow({required this.rank, required this.song});

  @override
  Widget build(BuildContext context) {
    final isTop3 = rank <= 3;
    final rankColors = [AppColors.cream, Colors.grey, AppColors.blue];

    return Container(
      color: isTop3 ? Colors.white.withValues(alpha: 0.02) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              rank.toString(),
              style: TextStyle(
                color: isTop3
                    ? rankColors[rank - 1]
                    : Colors.white.withValues(alpha: 0.3),
                fontFamily: 'Bitter',
                fontWeight: FontWeight.w700,
                fontSize: isTop3 ? 15 : 13,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              song.title,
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
          Expanded(
            flex: 2,
            child: Text(
              song.artist,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontFamily: 'Bitter',
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 70,
            child: Text(
              _fmt(song.plays),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'Bitter',
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(
            width: 70,
            child: Text(
              _fmt(song.uniqueListeners),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Bitter',
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              '${song.totalMinutes.toStringAsFixed(0)} min',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Bitter',
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.3),
        fontFamily: 'Bitter',
        fontWeight: FontWeight.w600,
        fontSize: 10,
        letterSpacing: 1,
      ),
    );
  }
}
