import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/common/widgets/add_to_playlist_button.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/utils/text_utils.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_bloc.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_state.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/pages/player_page.dart';

class FavouritePage extends StatefulWidget {
  const FavouritePage({super.key});

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  List<SongEntity> _songs = [];
  bool _loading = false;
  Set<String> _loadedIds = {};

  @override
  void initState() {
    super.initState();
    // Defer until the first frame so context.read is available
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialLoad());
  }

  /// Full fetch — only used on first mount.
  Future<void> _initialLoad() async {
    if (!mounted) return;
    final favoriteIds = context.read<FavoritesBloc>().state.favoriteIds;

    setState(() => _loading = true);

    final repo = context.read<SongRepository>();
    final loaded = <SongEntity>[];
    for (final id in favoriteIds) {
      try {
        loaded.add(await repo.serchSongById(id));
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _songs = loaded;
        _loadedIds = Set.of(favoriteIds);
        _loading = false;
      });
    }
  }

  /// Incremental sync — called by BlocListener on every favorites change.
  /// Removes instantly, fetches only newly added songs — no full reload.
  Future<void> _syncSongs() async {
    if (!mounted) return;
    final favoriteIds = context.read<FavoritesBloc>().state.favoriteIds;

    // Nothing actually changed
    if (_loadedIds.length == favoriteIds.length &&
        _loadedIds.containsAll(favoriteIds)) {
      return;
    }

    final added = favoriteIds.difference(_loadedIds);
    final removed = _loadedIds.difference(favoriteIds);

    // Update the tracker immediately
    _loadedIds = Set.of(favoriteIds);

    // ── Removals: instant, no API call ──────────────────────────────────
    if (removed.isNotEmpty) {
      setState(() => _songs.removeWhere((s) => removed.contains(s.id)));
    }

    // ── Additions: fetch only the new song(s) ───────────────────────────
    if (added.isNotEmpty && mounted) {
      final repo = context.read<SongRepository>();
      for (final id in added) {
        try {
          final song = await repo.serchSongById(id);
          if (mounted) setState(() => _songs.add(song));
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FavoritesBloc, FavoritesState>(
      listenWhen: (prev, curr) => prev.favoriteIds != curr.favoriteIds,
      listener: (context, state) => _syncSongs(),
      child: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return Center(
        child: LoadingAnimationWidget.staggeredDotsWave(
          color: AppColors.primary,
          size: 50,
        ),
      );
    }

    if (_songs.isEmpty) {
      return _buildEmpty(isDark);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.pink.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.pink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Favourites',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${_songs.length} song${_songs.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Play All button
              if (_songs.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    context.read<PlayerBloc>().add(
                      LoadPlaylist(_songs, startIndex: 0),
                    );
                    AppNavigation.push(
                      context,
                      PlayerPage(songId: _songs.first.id),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.55),
                        width: 1.4,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Play All',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Song list ─────────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
            itemCount: _songs.length,
            itemBuilder: (context, index) {
              final song = _songs[index];
              return _FavSongTile(
                song: song,
                index: index,
                isDark: isDark,
                allSongs: _songs,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.pink.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_border_rounded,
              color: AppColors.pink.withValues(alpha: 0.5),
              size: 44,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No favourites yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the ♥ on any song to add it here',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Song tile ──────────────────────────────────────────────────────────────
class _FavSongTile extends StatelessWidget {
  final SongEntity song;
  final int index;
  final bool isDark;
  final List<SongEntity> allSongs;

  const _FavSongTile({
    required this.song,
    required this.index,
    required this.isDark,
    required this.allSongs,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.read<PlayerBloc>().add(
          LoadPlaylist(allSongs, startIndex: index),
        );
        AppNavigation.push(context, PlayerPage(songId: song.id));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isDark
              ? AppColors.darkgrey.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.9),
          boxShadow: [
            BoxShadow(
              color: AppColors.pink.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.04),
          ),
        ),
        child: Row(
          children: [
            // Album art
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
                  color: AppColors.pink.withValues(alpha: 0.2),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: AppColors.pink,
                    size: 26,
                  ),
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
                    TextUtils.cleanString(song.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    TextUtils.cleanString(song.artistName),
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

            // Favourite (remove) button
            FavoriteButton(
              songId: song.id,
              size: 22,
              activeColor: AppColors.pink,
            ),

            const SizedBox(width: 4),

            // Add to playlist
            AddToPlaylistButton(songId: song.id, size: 22),

            const SizedBox(width: 6),

            // Play icon
            Icon(
              Icons.play_circle_outline_rounded,
              color: AppColors.primary,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
