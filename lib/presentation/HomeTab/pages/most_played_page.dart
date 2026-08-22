import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/services/frequent_playes_service.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/pages/player_page.dart';

class MostPlayedPage extends StatefulWidget {
  const MostPlayedPage({super.key});

  @override
  State<MostPlayedPage> createState() => _MostPlayedPageState();
}

class _MostPlayedPageState extends State<MostPlayedPage> {
  final FrequentPlayedService _service = FrequentPlayedService();
  List songs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ids = _service.getMostPlayed();
    final repo = context.read<SongRepository>();
    if (ids.isEmpty) {
      if (mounted) setState(() => loading = false);
      return;
    }
    final loaded = <dynamic>[];
    for (final id in ids) {
      final song = await repo.serchSongById(id);
      loaded.add(song);
    }
    if (mounted)
      setState(() {
        songs = loaded;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rankColors = [
      const Color(0xFFFFD700),
      const Color(0xFFC0C0C0),
      const Color(0xFFCD7F32),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Most Played')),
      body: loading
          ? Center(
              child: LoadingAnimationWidget.staggeredDotsWave(
                color: AppColors.primary,
                size: 50,
              ),
            )
          : songs.isEmpty
          ? const Center(
              child: Text('Play songs multiple times to see them here'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                final rank = index + 1;
                final rankColor = index < 3
                    ? rankColors[index]
                    : AppColors.primary;

                return GestureDetector(
                  onTap: () {
                    context.read<PlayerBloc>().add(LoadSong(song.id));
                    AppNavigation.push(context, PlayerPage(songId: song.id));
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: isDark
                          ? AppColors.darkgrey.withValues(alpha: 0.55)
                          : Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: rankColor.withValues(
                            alpha: index < 3 ? 0.2 : 0.08,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      border: Border.all(
                        color: index < 3
                            ? rankColor.withValues(alpha: 0.4)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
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
                                    size: 20,
                                  )
                                : Text(
                                    '$rank',
                                    style: TextStyle(
                                      color: rankColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            song.imageUrl,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (context, _, _) => Container(
                              width: 52,
                              height: 52,
                              color: rankColor.withValues(alpha: 0.2),
                              child: Icon(Icons.music_note, color: rankColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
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
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                song.artistName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white54
                                      : Colors.black45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FavoriteButton(songId: song.id, size: 22),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.play_circle_outline_rounded,
                          color: rankColor,
                          size: 30,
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
