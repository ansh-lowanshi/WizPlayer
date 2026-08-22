import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'dart:async';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/services/recently_played_service.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/pages/player_page.dart';

class RecentlyPlayedRow extends StatefulWidget {
  const RecentlyPlayedRow({super.key});

  @override
  State<RecentlyPlayedRow> createState() => _RecentlyPlayedRowState();
}

class _RecentlyPlayedRowState extends State<RecentlyPlayedRow> {
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  StreamSubscription? _subscription;

  List songs = [];
  bool loading = true;

  @override
  void didUpdateWidget(covariant RecentlyPlayedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadSongs();
  }

  @override
  void initState() {
    super.initState();
    _loadSongs();
    _subscription = Hive.box('app_storage')
        .watch(key: RecentlyPlayedService.key)
        .listen((_) {
          _loadSongs();
        });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    final ids = _recentService.getSongs();
    final repo = context.read<SongRepository>();

    if (ids.isEmpty) {
      if (mounted) setState(() => loading = false);
      return;
    }

    final loaded = <dynamic>[];
    for (final id in ids.take(10)) {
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
        height: 82,
        child: Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: AppColors.primary,
            size: 40,
          ),
        ),
      );
    }

    if (songs.isEmpty) {
      return _EmptyRecent();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 82,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: songs.length,
        padding: const EdgeInsets.only(bottom: 4),
        itemBuilder: (context, index) {
          final song = songs[index];

          return GestureDetector(
            onTap: () {
              context.read<PlayerBloc>().add(LoadSong(song.id));
              AppNavigation.push(context, PlayerPage(songId: song.id));
            },
            child: Container(
              width: 220,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: isDark
                    ? AppColors.darkgrey.withValues(alpha: 0.8)
                    : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.pink.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.05),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  // Square album art — left side, fills height
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                    child: Image.network(
                      song.imageUrl,
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, _) => Container(
                        width: 78,
                        height: 78,
                        color: AppColors.pink.withValues(alpha: 0.2),
                        child: const Icon(
                          Icons.music_note_rounded,
                          color: AppColors.pink,
                          size: 30,
                        ),
                      ),
                    ),
                  ),

                  // Song info — middle
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            song.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            song.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Animated wave indicator
                          Row(
                            children: List.generate(4, (i) {
                              final heights = [8.0, 14.0, 10.0, 6.0];
                              return Container(
                                width: 3,
                                height: heights[i],
                                margin: const EdgeInsets.only(right: 2.5),
                                decoration: BoxDecoration(
                                  color: AppColors.pink.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Play button — right side
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.pink.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.pink.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.pink,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyRecent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 78,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark
            ? AppColors.darkgrey.withValues(alpha: 0.5)
            : AppColors.grey.withValues(alpha: 0.15),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              color: AppColors.pink.withValues(alpha: 0.5),
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              'Nothing played yet — tap a song to start!',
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
