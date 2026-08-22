import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/dashboard/utils/csv_download.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reports',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFamily: 'Bitter',
            ),
          ),
          Text(
            'Export analytics data as CSV files',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontFamily: 'Bitter',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _ReportCard(
                title: 'Top Songs',
                description: 'Title, artist, plays, minutes',
                icon: Icons.music_note_rounded,
                color: AppColors.pink,
                onExport: () async {
                  final data = await ref.read(topSongsReportProvider.future);
                  final rows = [
                    ['Rank', 'Title', 'Artist', 'Plays', 'Minutes'],
                    ...data.asMap().entries.map((e) => [
                          e.key + 1,
                          e.value.title,
                          e.value.artist,
                          e.value.plays,
                          e.value.totalMinutes.toStringAsFixed(2),
                        ]),
                  ];
                  _downloadCsv(rows, 'top_songs');
                },
              ),
              _ReportCard(
                title: 'Top Artists',
                description: 'Artist, plays, listeners, minutes',
                icon: Icons.mic_rounded,
                color: AppColors.cream,
                onExport: () async {
                  final data = await ref.read(topArtistsReportProvider.future);
                  final rows = [
                    ['Rank', 'Artist', 'Plays', 'Unique Listeners', 'Minutes'],
                    ...data.asMap().entries.map((e) => [
                          e.key + 1,
                          e.value.artistName,
                          e.value.plays,
                          e.value.uniqueListeners,
                          e.value.totalMinutes.toStringAsFixed(2),
                        ]),
                  ];
                  _downloadCsv(rows, 'top_artists');
                },
              ),
              _ReportCard(
                title: 'Daily Stats',
                description: 'Last 30 days: songs, minutes, active users',
                icon: Icons.calendar_today_rounded,
                color: AppColors.primary,
                onExport: () async {
                  final data = await ref.read(dailyStatsProvider.future);
                  final rows = [
                    ['Date', 'Songs Played', 'Listening Minutes', 'Active Users', 'New Users'],
                    ...data.map((d) => [
                          d.dateKey,
                          d.songsPlayed,
                          d.listeningMinutes.toStringAsFixed(2),
                          d.activeUsers,
                          d.newUsers,
                        ]),
                  ];
                  _downloadCsv(rows, 'daily_stats');
                },
              ),
              _ReportCard(
                title: 'Weekly Stats',
                description: 'Last 12 weeks: songs, minutes, active users',
                icon: Icons.calendar_view_week_rounded,
                color: AppColors.blue,
                onExport: () async {
                  final data = await ref.read(weeklyStatsProvider.future);
                  final rows = [
                    ['Week', 'Songs Played', 'Listening Minutes', 'Active Users'],
                    ...data.map((w) => [
                          w.weekKey,
                          w.songsPlayed,
                          w.listeningMinutes.toStringAsFixed(2),
                          w.activeUsers,
                        ]),
                  ];
                  _downloadCsv(rows, 'weekly_stats');
                },
              ),
              _ReportCard(
                title: 'User List',
                description: 'All users: name, songs, minutes, dates',
                icon: Icons.people_rounded,
                color: const Color(0xffA78BFA),
                onExport: () async {
                  final data = await ref.read(allUsersReportProvider.future);
                  final rows = [
                    ['Name', 'Total Songs', 'Total Minutes', 'Last Active', 'Joined'],
                    ...data.map((u) => [
                          u.name,
                          u.totalSongsPlayed,
                          u.totalMinutes.toStringAsFixed(2),
                          u.lastActive.toIso8601String(),
                          u.createdAt.toIso8601String(),
                        ]),
                  ];
                  _downloadCsv(rows, 'users');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _downloadCsv(List<List<dynamic>> rows, String filename) {
    final csv = const ListToCsvConverter().convert(rows);
    final bytes = utf8.encode(csv);
    downloadCsvFile(bytes, filename);
  }
}

class _ReportCard extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Future<void> Function() onExport;

  const _ReportCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onExport,
  });

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: widget.color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(widget.icon, color: widget.color, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Bitter',
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontFamily: 'Bitter',
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() => _loading = true);
                        try {
                          await widget.onExport();
                        } finally {
                          if (mounted) setState(() => _loading = false);
                        }
                      },
                icon: _loading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download_rounded, size: 16),
                label: Text(
                  _loading ? 'Exporting…' : 'Export CSV',
                  style: const TextStyle(fontFamily: 'Bitter', fontSize: 13),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
