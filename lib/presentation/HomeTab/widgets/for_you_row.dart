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

class ForYouRow extends StatefulWidget {
  const ForYouRow({super.key});

  @override
  State<ForYouRow> createState() => _ForYouRowState();
}

class _ForYouRowState extends State<ForYouRow> {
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
  void didUpdateWidget(covariant ForYouRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    final ids = _frequentService.getSoundTrack();
    final repo = context.read<SongRepository>();

    if (ids.isEmpty) {
      setState(() {
        loading = false;
      });
      return;
    }

    final loaded = <dynamic>[];
    for (final id in ids.take(8)) {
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
        height: 200,
        child: Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: AppColors.primary,
            size: 40,
          ),
        ),
      );
    }

    if (songs.isEmpty) {
      return _EmptyForYou();
    }

    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: songs.length,
        padding: const EdgeInsets.only(bottom: 4),
        itemBuilder: (context, index) {
          final song = songs[index];

          // Cycle through accent colors for variety
          final accentColors = [
            AppColors.primary,
            AppColors.pink,
            AppColors.blue,
            AppColors.cream,
          ];
          final accent = accentColors[index % accentColors.length];

          return GestureDetector(
            onTap: () {
              context.read<PlayerBloc>().add(LoadSong(song.id));
              AppNavigation.push(context, PlayerPage(songId: song.id));
            },
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Album art
                    Image.network(
                      song.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, _) => Container(
                        color: accent.withValues(alpha: 0.2),
                        child: Icon(Icons.music_note, color: accent, size: 48),
                      ),
                    ),

                    // Gradient overlay
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.75),
                          ],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),

                    // Favourite button top-left
                    Positioned(
                      top: 10,
                      left: 10,
                      child: FavoriteButton(
                        songId: song.id,
                        size: 20,
                        activeColor: AppColors.pink,
                        inactiveColor: Colors.white60,
                      ),
                    ),

                    // Small play icon top-right
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),

                    // Song info at bottom
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            song.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            song.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyForYou extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 120,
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
              Icons.headphones_rounded,
              color: AppColors.primary.withValues(alpha: 0.5),
              size: 36,
            ),
            const SizedBox(height: 8),
            Text(
              'Play some songs to get recommendations',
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
