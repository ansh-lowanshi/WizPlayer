import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/dashboard/widgets/bar_chart_widget.dart';
import 'package:wiz_player/dashboard/widgets/line_chart_widget.dart';
import 'package:wiz_player/dashboard/widgets/stat_card.dart';

class DashboardOverviewPage extends ConsumerWidget {
  const DashboardOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(overviewProvider);
    final totalUsersAsync = ref.watch(totalUsersProvider);
    final activeUsersAsync = ref.watch(activeUsersTodayProvider);
    final dailyAsync = ref.watch(dailyStatsProvider);
    final weeklyAsync = ref.watch(weeklyStatsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Overview', Icons.dashboard_rounded),
          const SizedBox(height: 16),

          // ─── Stats cards ──────────────────────────────────────────────────
          LayoutBuilder(builder: (context, constraints) {
            final crossAxis = constraints.maxWidth > 900 ? 4 : 2;
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxis,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                // Total Users — from count() query
                totalUsersAsync.when(
                  data: (n) => StatCard(
                    title: 'Total Users',
                    value: n.toString(),
                    icon: Icons.people_rounded,
                    color: AppColors.primary,
                  ),
                  loading: () => const StatCard(
                    title: 'Total Users',
                    value: '—',
                    icon: Icons.people_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Total Users',
                    value: 'Error',
                    icon: Icons.people_rounded,
                  ),
                ),

                // Active Today — from count() query
                activeUsersAsync.when(
                  data: (n) => StatCard(
                    title: 'Active Today',
                    value: n.toString(),
                    icon: Icons.trending_up_rounded,
                    color: AppColors.cream,
                  ),
                  loading: () => const StatCard(
                    title: 'Active Today',
                    value: '—',
                    icon: Icons.trending_up_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Active Today',
                    value: 'Error',
                    icon: Icons.trending_up_rounded,
                  ),
                ),

                // Songs today & minutes today — from overview stream
                overviewAsync.when(
                  data: (ov) => StatCard(
                    title: 'Songs Today',
                    value: ov.songsPlayedToday.toString(),
                    icon: Icons.music_note_rounded,
                    color: AppColors.pink,
                  ),
                  loading: () => const StatCard(
                    title: 'Songs Today',
                    value: '—',
                    icon: Icons.music_note_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Songs Today',
                    value: 'Error',
                    icon: Icons.music_note_rounded,
                  ),
                ),

                overviewAsync.when(
                  data: (ov) => StatCard(
                    title: 'Minutes Today',
                    value: ov.listeningMinutesToday.toStringAsFixed(0),
                    icon: Icons.timer_rounded,
                    color: AppColors.blue,
                  ),
                  loading: () => const StatCard(
                    title: 'Minutes Today',
                    value: '—',
                    icon: Icons.timer_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Minutes Today',
                    value: 'Error',
                    icon: Icons.timer_rounded,
                  ),
                ),

                overviewAsync.when(
                  data: (ov) => StatCard(
                    title: 'Total Songs Played',
                    value: _formatBig(ov.totalSongsPlayed),
                    icon: Icons.library_music_rounded,
                    color: const Color(0xffA78BFA),
                  ),
                  loading: () => const StatCard(
                    title: 'Total Songs Played',
                    value: '—',
                    icon: Icons.library_music_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Total Songs Played',
                    value: 'Error',
                    icon: Icons.library_music_rounded,
                  ),
                ),

                overviewAsync.when(
                  data: (ov) => StatCard(
                    title: 'Total Minutes',
                    value: _formatBig(ov.totalListeningMinutes.toInt()),
                    icon: Icons.hourglass_bottom_rounded,
                    color: const Color(0xff34D399),
                  ),
                  loading: () => const StatCard(
                    title: 'Total Minutes',
                    value: '—',
                    icon: Icons.hourglass_bottom_rounded,
                    isLoading: true,
                  ),
                  error: (_, _) => const StatCard(
                    title: 'Total Minutes',
                    value: 'Error',
                    icon: Icons.hourglass_bottom_rounded,
                  ),
                ),
              ],
            );
          }),

          const SizedBox(height: 32),

          // ─── Daily plays chart ─────────────────────────────────────────────
          _sectionHeader('Daily Plays (last 30 days)', Icons.bar_chart_rounded),
          const SizedBox(height: 12),
          _chartCard(
            dailyAsync.when(
              data: (stats) => DashboardLineChart(
                values: stats.map((s) => s.songsPlayed.toDouble()).toList(),
                labels: stats.map((s) => s.dateKey).toList(),
                lineColor: AppColors.primary,
                unit: 'songs',
              ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
            ),
          ),

          const SizedBox(height: 24),

          // ─── Daily minutes chart ───────────────────────────────────────────
          _sectionHeader(
              'Daily Listening Minutes (last 30 days)', Icons.timeline_rounded),
          const SizedBox(height: 12),
          _chartCard(
            dailyAsync.when(
              data: (stats) => DashboardLineChart(
                values: stats.map((s) => s.listeningMinutes).toList(),
                labels: stats.map((s) => s.dateKey).toList(),
                lineColor: AppColors.cream,
                unit: 'min',
              ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
            ),
          ),

          const SizedBox(height: 24),

          // ─── Weekly plays chart ────────────────────────────────────────────
          _sectionHeader(
              'Weekly Plays (last 12 weeks)', Icons.calendar_view_week_rounded),
          const SizedBox(height: 12),
          _chartCard(
            weeklyAsync.when(
              data: (stats) => DashboardBarChart(
                labels: stats.map((s) => s.weekKey).toList(),
                values: stats.map((s) => s.songsPlayed.toDouble()).toList(),
                barColor: AppColors.blue,
                unit: 'songs',
              ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, {Color? accent}) {
    final color = accent ?? AppColors.primary;
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Bitter',
          ),
        ),
      ],
    );
  }

  Widget _chartCard(Widget child) {
    return Container(
      height: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }

  String _formatBig(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}
