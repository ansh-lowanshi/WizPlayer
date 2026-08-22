import 'package:flutter/material.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/presentation/HomeTab/pages/artists_page.dart';
import 'package:wiz_player/presentation/HomeTab/pages/for_you_page.dart';
import 'package:wiz_player/presentation/HomeTab/pages/most_played_page.dart';
import 'package:wiz_player/presentation/HomeTab/pages/recently_played_page.dart';
import 'package:wiz_player/presentation/HomeTab/widgets/artists_row.dart';
import 'package:wiz_player/presentation/HomeTab/widgets/for_you_row.dart';
import 'package:wiz_player/presentation/HomeTab/widgets/most_played_row.dart';
import 'package:wiz_player/presentation/HomeTab/widgets/recently_played_row.dart';

/// Main home tab page containing sections for recommendations, history, most played, and artists.
class HomeTabPage extends StatefulWidget {
  const HomeTabPage({super.key});

  @override
  State<HomeTabPage> createState() => _HomeTabPageState();
}

class _HomeTabPageState extends State<HomeTabPage> {
  int refreshKey = 0;

  Future<void> _refreshHome() async {
    setState(() {
      refreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshHome,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── FOR YOU ──────────────────────────────────────────
                _SectionHeader(
                  title: 'For You',
                  subtitle: 'Based on your listening',
                  icon: Icons.auto_awesome_rounded,
                  iconColor: AppColors.primary,
                  onSeeAll: () =>
                      AppNavigation.push(context, const ForYouPage()),
                ),
                const SizedBox(height: 12),
                ForYouRow(key: ValueKey('fyr_$refreshKey')),

                const SizedBox(height: 28),

                // ── RECENTLY PLAYED ───────────────────────────────────
                _SectionHeader(
                  title: 'Recently Played',
                  subtitle: 'Continue where you left off',
                  icon: Icons.history_rounded,
                  iconColor: AppColors.pink,
                  onSeeAll: () => AppNavigation.push(
                    context,
                    RecentlyPlayedPage(key: ValueKey(refreshKey)),
                  ),
                ),
                const SizedBox(height: 12),
                RecentlyPlayedRow(key: ValueKey('rpr_$refreshKey')),

                const SizedBox(height: 28),

                // ── MOST PLAYED ───────────────────────────────────────
                _SectionHeader(
                  title: 'Most Played',
                  subtitle: 'Your all-time favourites',
                  icon: Icons.bar_chart_rounded,
                  iconColor: const Color(0xFFFFD700),
                  onSeeAll: () =>
                      AppNavigation.push(context, const MostPlayedPage()),
                ),
                const SizedBox(height: 12),
                MostPlayedRow(key: ValueKey('mpr_$refreshKey')),

                const SizedBox(height: 28),

                // ── ARTISTS ───────────────────────────────────────────
                _SectionHeader(
                  title: 'Artists',
                  subtitle: 'Artists you\'ve been listening to',
                  icon: Icons.people_alt_rounded,
                  iconColor: AppColors.blue,
                  onSeeAll: () =>
                      AppNavigation.push(context, const ArtistsPage()),
                ),
                const SizedBox(height: 12),
                ArtistsRow(key: ValueKey('ar_$refreshKey')),

                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable section header with icon, title, subtitle and "See All" button.
class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Icon badge
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),

        const SizedBox(width: 10),

        // Title + subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              ),
            ],
          ),
        ),

        // See All button
        GestureDetector(
          onTap: onSeeAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 3),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
