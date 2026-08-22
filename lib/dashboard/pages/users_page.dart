import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/models/analytics_user_model.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';

class UsersPage extends ConsumerWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);
    final totalAsync = ref.watch(totalUsersProvider);
    final activeAsync = ref.watch(activeUsersTodayProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Users',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Bitter',
                ),
              ),
              const Spacer(),
              // Refresh button (re-runs count() queries)
              IconButton(
                icon: const Icon(Icons.refresh_rounded,
                    color: AppColors.primary),
                onPressed: () {
                  ref.invalidate(totalUsersProvider);
                  ref.invalidate(activeUsersTodayProvider);
                },
                tooltip: 'Refresh counts',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Count chips
          Row(
            children: [
              _CountChip(
                label: 'Total Users',
                asyncValue: totalAsync,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              _CountChip(
                label: 'Active Today',
                asyncValue: activeAsync,
                color: AppColors.cream,
              ),
            ],
          ),

          const SizedBox(height: 24),

          usersAsync.when(
            data: (users) => _UsersTable(users: users),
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

class _CountChip extends StatelessWidget {
  final String label;
  final AsyncValue<int> asyncValue;
  final Color color;

  const _CountChip({
    required this.label,
    required this.asyncValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          asyncValue.when(
            data: (n) => Text(
              n.toString(),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'Bitter',
              ),
            ),
            loading: () =>
                const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
            error: (_, _) =>
                const Text('—', style: TextStyle(color: Colors.grey)),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontFamily: 'Bitter',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _UsersTable extends StatelessWidget {
  final List<AnalyticsUserModel> users;
  const _UsersTable({required this.users});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return Text(
        'No users yet.',
        style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3), fontFamily: 'Bitter'),
      );
    }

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
          ...users.asMap().entries.map((e) {
            final user = e.value;
            final idx = e.key;
            return Column(
              children: [
                _UserRow(user: user),
                if (idx < users.length - 1)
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
          Expanded(flex: 2, child: _h('Name')),
          SizedBox(width: 80, child: _h('Songs')),
          SizedBox(width: 90, child: _h('Minutes')),
          SizedBox(width: 120, child: _h('Last Active')),
          SizedBox(width: 100, child: _h('Joined')),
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
}

class _UserRow extends ConsumerWidget {
  final AnalyticsUserModel user;
  const _UserRow({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActiveToday = DateTime.now()
            .difference(user.lastActive)
            .inHours <
        24;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActiveToday
                        ? AppColors.primary
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Bitter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              user.totalSongsPlayed.toString(),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'Bitter',
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '${user.totalMinutes.toStringAsFixed(0)} min',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Bitter',
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Text(
              _fmt(user.lastActive),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Bitter',
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              _fmtDate(user.createdAt),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontFamily: 'Bitter',
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.pink, size: 20),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkBackground,
        title: const Text('Delete User', style: TextStyle(color: Colors.white, fontFamily: 'Bitter')),
        content: Text('Are you sure you want to delete user "${user.name}"?',
            style: const TextStyle(color: Colors.white70, fontFamily: 'Bitter')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (delete == true && context.mounted) {
      try {
        await AnalyticsRepository.instance.deleteUser(user.uid);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('User ${user.name} deleted')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e\nCheck your Firebase Rules to ensure "delete" is allowed!'),
              backgroundColor: AppColors.pink,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  String _fmt(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String _fmtDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year.toString().substring(2)}';
}
