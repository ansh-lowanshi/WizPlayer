import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'dart:async';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/services/frequent_playes_service.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/pages/player_page.dart';

class MostPlayedRow extends StatefulWidget {
  const MostPlayedRow({super.key});

  @override
  State<MostPlayedRow> createState() => _MostPlayedRowState();
}

class _MostPlayedRowState extends State<MostPlayedRow> {
  final FrequentPlayedService _frequentService = FrequentPlayedService();
  StreamSubscription? _subscription;

  List songs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadSongs();
    _subscription = Hive.box('app_storage')
        .watch(key: FrequentPlayedService.key)
        .listen((_) {
          _loadSongs();
        });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MostPlayedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    final ids = _frequentService.getMostPlayed();
    final repo = context.read<SongRepository>();

    if (ids.isEmpty) {
      if (mounted) setState(() => loading = false);
      return;
    }

    final loaded = <dynamic>[];
    for (final id in ids.take(6)) {
      final song = await repo.serchSongById(id);
      loaded.add(song);
    }

    if (mounted) {
      setState(() {
        songs = loaded;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return SizedBox(
        height: 120,
        child: Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: AppColors.primary,
            size: 40,
          ),
        ),
      );
    }

    if (songs.isEmpty) {
      return _EmptyMostPlayed();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Rank medal colors
    final rankColors = [
      const Color(0xFFFFD700), // Gold
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFFCD7F32), // Bronze
      AppColors.primary,
      AppColors.pink,
      AppColors.blue,
    ];

    return Column(
      children: List.generate(songs.length, (index) {
        final song = songs[index];
        final rankColor =
            rankColors[index < rankColors.length
                ? index
                : rankColors.length - 1];
        final rank = index + 1;

        return GestureDetector(
          onTap: () {
            context.read<PlayerBloc>().add(LoadSong(song.id));
            AppNavigation.push(context, PlayerPage(songId: song.id));
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: isDark
                  ? AppColors.darkgrey.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.8),
              boxShadow: [
                BoxShadow(
                  color: rankColor.withValues(alpha: index < 3 ? 0.18 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: index < 3
                    ? rankColor.withValues(alpha: 0.35)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Rank badge
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: rankColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: rankColor.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: rank <= 3
                        ? Icon(
                            rank == 1
                                ? Icons.workspace_premium_rounded
                                : Icons.military_tech_rounded,
                            color: rankColor,
                            size: 18,
                          )
                        : Text(
                            '$rank',
                            style: TextStyle(
                              color: rankColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),

                const SizedBox(width: 12),

                // Album art
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    song.imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, _, _) => Container(
                      width: 48,
                      height: 48,
                      color: rankColor.withValues(alpha: 0.2),
                      child: Icon(Icons.music_note, color: rankColor, size: 24),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Song info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        song.artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white54 : Colors.black45,
                        ),
                      ),
                    ],
                  ),
                ),

                // Favourite + Play icon
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FavoriteButton(songId: song.id, size: 20),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.play_circle_outline_rounded,
                      color: rankColor,
                      size: 28,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _EmptyMostPlayed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark
            ? AppColors.darkgrey.withValues(alpha: 0.5)
            : AppColors.grey.withValues(alpha: 0.15),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bar_chart_rounded,
              color: AppColors.primary.withValues(alpha: 0.5),
              size: 32,
            ),
            const SizedBox(height: 6),
            Text(
              'Play songs more than once to see them here',
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black45,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
