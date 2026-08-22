import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/utils/text_utils.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/entities/user_playlist_entity.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_bloc.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_event.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_state.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/widgets/mini_player.dart';

class UserPlaylistDetailPage extends StatefulWidget {
  final String playlistId;

  const UserPlaylistDetailPage({super.key, required this.playlistId});

  @override
  State<UserPlaylistDetailPage> createState() =>
      _UserPlaylistDetailPageState();
}

class _UserPlaylistDetailPageState extends State<UserPlaylistDetailPage> {
  List<SongEntity> _songs = [];
  bool _loading = false;
  UserPlaylistEntity? _playlist;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSongs());
  }

  Future<void> _loadSongs() async {
    if (!mounted) return;
    final state = context.read<UserPlaylistBloc>().state;
    _playlist = state.playlists.firstWhere(
      (p) => p.id == widget.playlistId,
      orElse: () => UserPlaylistEntity(
        id: widget.playlistId,
        name: 'Playlist',
        createdAt: DateTime.now(),
        songIds: [],
      ),
    );

    if (_playlist!.songIds.isEmpty) {
      setState(() {
        _songs = [];
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    final repo = context.read<SongRepository>();
    final loaded = <SongEntity>[];
    for (final id in _playlist!.songIds) {
      try {
        loaded.add(await repo.serchSongById(id));
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _songs = loaded;
        _loading = false;
      });
    }
  }

  // Re-fetch if the bloc emitted (song removed or playlist renamed)
  void _syncFromState(UserPlaylistState state) {
    final pl =
        state.playlists.where((p) => p.id == widget.playlistId).firstOrNull;
    if (pl == null) {
      // Playlist was deleted — pop back
      Navigator.maybePop(context);
      return;
    }
    // Remove songs that are no longer in the playlist
    if (mounted) {
      setState(() {
        _songs = _songs.where((s) => pl.songIds.contains(s.id)).toList();
        _playlist = pl;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocListener<UserPlaylistBloc, UserPlaylistState>(
      listenWhen: (prev, curr) => prev != curr,
      listener: (context, state) => _syncFromState(state),
      child: Scaffold(
        body: Stack(
          children: [
            _buildContent(isDark),
            Align(
                alignment: AlignmentGeometry.bottomCenter,
                child: MiniPlayer()),
            Positioned(
              top: 10,
              left: 10,
              child: SafeArea(
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 28,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    if (_loading) {
      return Center(
        child: LoadingAnimationWidget.staggeredDotsWave(
          color: AppColors.primary,
          size: 50,
        ),
      );
    }

    final playlist = _playlist;
    final gradients = [
      [const Color(0xFF17C3B2), const Color(0xFF227C9D)],
      [const Color(0xFFFE6D73), const Color(0xFFFFCB77)],
      [const Color(0xFF8E44AD), const Color(0xFF3498DB)],
      [const Color(0xFFF39C12), const Color(0xFFD35400)],
      [const Color(0xFF1ABC9C), const Color(0xFF2C3E50)],
      [const Color(0xFFE74C3C), const Color(0xFF9B59B6)],
    ];
    final idx =
        (playlist?.id.codeUnits.fold(0, (a, b) => a + b) ?? 0) %
            gradients.length;
    final grad = gradients[idx];

    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [grad[0].withValues(alpha: 0.6), grad[1].withValues(alpha: 0.3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            color: isDark
                ? Colors.black.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.45),
          ),
        ),

        CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 80, bottom: 20),
                child: Column(
                  children: [
                    // Cover art
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: LinearGradient(
                          colors: grad,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: grad[0].withValues(alpha: 0.45),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.queue_music_rounded,
                        size: 80,
                        color: Colors.white54,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          Text(
                            playlist?.name ?? 'Playlist',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_songs.length} song${_songs.length == 1 ? '' : 's'}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.black54,
                                ),
                              ),
                              if (_songs.isNotEmpty)
                                IconButton(
                                  onPressed: () {
                                    context.read<PlayerBloc>().add(
                                          LoadPlaylist(_songs, startIndex: 0),
                                        );
                                  },
                                  icon: Icon(
                                    Icons.play_circle,
                                    size: 45,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Empty state
            if (_songs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.music_off_rounded,
                      size: 64,
                      color: isDark ? Colors.white24 : Colors.black26,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No songs yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add songs using the  icon on any song',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),

            // Song list
            if (_songs.isNotEmpty)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final song = _songs[index];
                    return _SongTile(
                      song: song,
                      index: index,
                      isDark: isDark,
                      playlistId: widget.playlistId,
                      allSongs: _songs,
                    );
                  },
                  childCount: _songs.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ],
    );
  }
}

// ── Song tile ──────────────────────────────────────────────────────────────────
class _SongTile extends StatelessWidget {
  final SongEntity song;
  final int index;
  final bool isDark;
  final String playlistId;
  final List<SongEntity> allSongs;

  const _SongTile({
    required this.song,
    required this.index,
    required this.isDark,
    required this.playlistId,
    required this.allSongs,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          song.imageUrl,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (context, _, _) => Container(
            width: 48,
            height: 48,
            color: AppColors.primary.withValues(alpha: 0.2),
            child: const Icon(Icons.music_note_rounded,
                color: AppColors.primary, size: 24),
          ),
        ),
      ),
      title: Text(
        TextUtils.cleanString(song.name),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        TextUtils.cleanString(song.artistName),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: isDark ? Colors.white54 : Colors.black45,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FavoriteButton(songId: song.id, size: 20),
          const SizedBox(width: 4),
          // Remove from playlist
          IconButton(
            icon: Icon(
              Icons.remove_circle_outline_rounded,
              color: AppColors.pink.withValues(alpha: 0.7),
              size: 22,
            ),
            onPressed: () {
              context.read<UserPlaylistBloc>().add(
                    RemoveSongFromPlaylist(playlistId, song.id),
                  );
            },
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
      onTap: () {
        context.read<PlayerBloc>().add(
              LoadPlaylist(allSongs, startIndex: index),
            );
      },
    );
  }
}
