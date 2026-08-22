import 'package:flutter/material.dart';
import 'package:wiz_player/analytics/models/live_activity_model.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';

/// Shows who is currently listening — streams from live_activity collection.
class LiveActivityPanel extends StatelessWidget {
  final List<LiveActivityModel> activities;

  const LiveActivityPanel({super.key, required this.activities});

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.headphones_rounded,
                color: Colors.white.withValues(alpha: 0.2), size: 20),
            const SizedBox(width: 10),
            Text(
              'No one is listening right now',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontFamily: 'Bitter',
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: activities.map((a) => _ActivityTile(activity: a)).toList(),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final LiveActivityModel activity;
  const _ActivityTile({required this.activity});

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(activity.startedAt);
    final elapsedStr = _formatDuration(elapsed);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Pulsing dot
          _PulseDot(),
          const SizedBox(width: 12),
          // Song info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.currentSong,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Bitter',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  activity.artist,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontFamily: 'Bitter',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                elapsedStr,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontFamily: 'Bitter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                activity.device,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 10,
                  fontFamily: 'Bitter',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '${h}h ${m}m';
    return '$m:$s';
  }
}

class _PulseDot extends StatefulWidget {
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween(begin: 0.3, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, _) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: _anim.value),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: _anim.value * 0.6),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}
