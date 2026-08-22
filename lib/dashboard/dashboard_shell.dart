import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/dashboard/pages/access_codes_page.dart';
import 'package:wiz_player/dashboard/pages/artists_page.dart';
import 'package:wiz_player/dashboard/pages/dashboard_overview_page.dart';
import 'package:wiz_player/dashboard/pages/reports_page.dart';
import 'package:wiz_player/dashboard/pages/songs_page.dart';
import 'package:wiz_player/dashboard/pages/users_page.dart';

/// Top-level admin dashboard shell with persistent sidebar navigation.
class DashboardShell extends ConsumerStatefulWidget {
  const DashboardShell({super.key});

  @override
  ConsumerState<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends ConsumerState<DashboardShell> {
  int _selectedIndex = 0;

  static const _navItems = [
    _NavItem(Icons.dashboard_rounded, 'Overview'),
    _NavItem(Icons.vpn_key_rounded, 'Access Codes'),
    _NavItem(Icons.people_rounded, 'Users'),
    _NavItem(Icons.music_note_rounded, 'Songs'),
    _NavItem(Icons.mic_rounded, 'Artists'),
    _NavItem(Icons.download_rounded, 'Reports'),
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    final sidebar = Container(
      width: 250,
      decoration: BoxDecoration(
        color: const Color(0xff111111),
        border: Border(
          right: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xff0a8a7e)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.music_note_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WizPlayer',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Bitter',
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Admin',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontFamily: 'Bitter',
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),

          // Nav items
          ..._navItems.asMap().entries.map((e) {
            final idx = e.key;
            final item = e.value;
            final isSelected = idx == _selectedIndex;

            return _NavTile(
              item: item,
              isSelected: isSelected,
              badge: 0,
              onTap: () {
                setState(() => _selectedIndex = idx);
                if (!isDesktop) Navigator.pop(context); // Close drawer
              },
            );
          }),

          const Spacer(),

          // Footer
          if (!kIsWeb)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back to App'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'WizPlayer Analytics\nv1.0',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.2),
                fontFamily: 'Bitter',
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Row(
          children: [
            sidebar,
            Expanded(child: _buildPage(_selectedIndex)),
          ],
        ),
      );
    } else {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: const Color(0xff111111),
          title: Text(
            _navItems[_selectedIndex].label,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Bitter',
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
        ),
        drawer: Drawer(
          backgroundColor: const Color(0xff111111),
          child: sidebar,
        ),
        body: _buildPage(_selectedIndex),
      );
    }
  }

  Widget _buildPage(int index) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: KeyedSubtree(
        key: ValueKey(index),
        child: switch (index) {
          0 => const DashboardOverviewPage(),
          1 => const AccessCodesPage(),
          2 => const UsersPage(),
          3 => const SongsPage(),
          4 => const ArtistsPage(),
          5 => const ReportsPage(),
          _ => const SizedBox(),
        },
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

class _NavTile extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final int badge;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.isSelected,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.3)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              item.icon,
              size: 18,
              color: isSelected
                  ? AppColors.primary
                  : Colors.white.withValues(alpha: 0.4),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.4),
                  fontFamily: 'Bitter',
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w400,
                  fontSize: 13,
                ),
              ),
            ),
            if (badge > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.pink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
