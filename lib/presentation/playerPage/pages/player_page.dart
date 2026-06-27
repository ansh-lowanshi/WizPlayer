import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/utils/text_utils.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_state.dart';

class PlayerPage extends StatefulWidget {
  final String songId;

  const PlayerPage({super.key, required this.songId});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  void _showQueueSheet(
    BuildContext context,
    List<SongEntity> queue,
    int currentIndex,
  ) {
    final playerBloc = context.read<PlayerBloc>();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark
        ? AppColors.darkBackground.withOpacity(0.97)
        : AppColors.lightBackground.withOpacity(0.97);
    final onSurface = theme.colorScheme.onSurface;
    final dividerColor = isDark ? Colors.white12 : Colors.black12;
    final subtitleColor = isDark ? Colors.white54 : Colors.black45;
    final trailingColor = isDark ? Colors.white38 : Colors.black38;
    final handleColor = isDark ? Colors.white30 : Colors.black26;
    final emptyIconColor = isDark ? Colors.white30 : Colors.black26;
    final emptyTextColor = isDark ? Colors.white38 : Colors.black38;
    final tileHoverColor = isDark
        ? Colors.white10
        : Colors.black.withOpacity(0.06);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return BlocProvider.value(
          value: playerBloc,
          child: BlocBuilder<PlayerBloc, PlayerState>(
            builder: (context, state) {
              final upcoming = state.queue
                  .skip(state.currentIndex + 1)
                  .toList();

              return DraggableScrollableSheet(
                initialChildSize: 0.55,
                minChildSize: 0.35,
                maxChildSize: 0.92,
                builder: (_, scrollController) {
                  return ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: Container(
                        decoration: BoxDecoration(
                          color: sheetBg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Handle bar
                            Container(
                              margin: const EdgeInsets.only(top: 12, bottom: 8),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: handleColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),

                            // Header row
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.queue_music_rounded,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'UP NEXT',
                                    style: TextStyle(
                                      color: onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(
                                        0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.primary.withOpacity(
                                          0.4,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '${upcoming.length} songs',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Divider(color: dividerColor, height: 1),

                            if (upcoming.isEmpty)
                              Expanded(
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.hourglass_empty_rounded,
                                        color: emptyIconColor,
                                        size: 40,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'AI is picking songs for you…',
                                        style: TextStyle(
                                          color: emptyTextColor,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Expanded(
                                child: ListView.builder(
                                  controller: scrollController,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  itemCount: upcoming.length,
                                  itemBuilder: (ctx, i) {
                                    final song = upcoming[i];
                                    return Material(
                                      color: Colors.transparent,
                                      child: ListTile(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 4,
                                            ),
                                        leading: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: Image.network(
                                            song.imageUrl,
                                            width: 50,
                                            height: 50,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                                  width: 50,
                                                  height: 50,
                                                  color: tileHoverColor,
                                                  child: Icon(
                                                    Icons.music_note,
                                                    color: emptyIconColor,
                                                  ),
                                                ),
                                          ),
                                        ),
                                        title: Text(
                                          TextUtils.cleanString(song.name),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: onSurface,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          TextUtils.cleanString(
                                            song.artistName,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: subtitleColor,
                                            fontSize: 12,
                                          ),
                                        ),
                                        trailing: FavoriteButton(
                                          songId: song.id,
                                          size: 24,
                                          activeColor: AppColors.pink,
                                          inactiveColor: isDark
                                              ? Colors.white60
                                              : Colors.black,
                                        ),
                                        onTap: () {
                                          final globalIndex =
                                              state.currentIndex + 1 + i;
                                          Navigator.pop(ctx);
                                          context.read<PlayerBloc>().add(
                                            LoadPlaylist(
                                              state.queue,
                                              startIndex: globalIndex,
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: BlocConsumer<PlayerBloc, PlayerState>(
        listenWhen: (prev, curr) =>
            curr.suggestionStatus != prev.suggestionStatus,
        listener: (context, state) {
          if (state.suggestionStatus == SuggestionStatus.loading) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Loading songs…',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                backgroundColor: isDark
                    ? AppColors.darkBackground
                    : AppColors.lightBackground,
              ),
            );
          } else if (state.suggestionStatus == SuggestionStatus.loaded) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${state.queue.length - state.currentIndex - 1} songs added in queue',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                backgroundColor: isDark
                    ? AppColors.darkBackground
                    : AppColors.lightBackground,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.isLoading) {
            return Center(
              child: LoadingAnimationWidget.staggeredDotsWave(
                color: AppColors.primary,
                size: 50,
              ),
            );
          }

          if (state.error != null) {
            return Center(child: Text(state.error!));
          }

          final song = state.song;

          if (song == null) {
            return const Center(child: Text('No Song Found'));
          }

          return Stack(
            fit: StackFit.loose,
            children: [
              Image.network(song.imageUrl, fit: BoxFit.cover),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(color: Colors.black.withOpacity(0.4)),
              ),

              // ── Back button ──────────────────────────────────────────
              Positioned(
                top: 10,
                left: 10,
                child: SafeArea(
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.white,
                      size: 28,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),

              // ── Main content ─────────────────────────────────────────
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(35),
                        child: Image.network(song.imageUrl, height: 350),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        TextUtils.cleanString(song.name),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        TextUtils.cleanString(song.artistName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 20),

                      Slider(
                        padding: const EdgeInsets.fromLTRB(5, 0, 5, 0),
                        thumbColor: AppColors.cream,
                        min: 0,
                        max: state.duration.inSeconds.toDouble(),
                        value: state.position.inSeconds
                            .clamp(0, state.duration.inSeconds)
                            .toDouble(),
                        activeColor: AppColors.primary,
                        inactiveColor: Colors.grey[300],
                        onChanged: (value) {
                          context.read<PlayerBloc>().seek(
                            Duration(seconds: value.toInt()),
                          );
                        },
                      ),
                      const SizedBox(height: 2),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(5, 0, 5, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(state.position)),
                            Text(
                              '-${_formatDuration(state.duration - state.position)}',
                            ),
                          ],
                        ),
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // ♥ Favourite — left of Previous
                          FavoriteButton(
                            songId: song.id,
                            size: 28,
                            activeColor: AppColors.pink,
                            inactiveColor: isDark
                                ? Colors.white60
                                : Colors.black,
                          ),
                          const SizedBox(width: 20),
                          IconButton(
                            iconSize: 40,
                            onPressed: () {
                              context.read<PlayerBloc>().add(PlayPrevious());
                            },
                            icon: const Icon(Icons.skip_previous),
                          ),
                          const SizedBox(width: 20),
                          IconButton(
                            iconSize: 64,
                            onPressed: () {
                              context.read<PlayerBloc>().add(PlayPause());
                            },
                            icon: Icon(
                              state.isPlaying
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_fill,
                            ),
                          ),
                          const SizedBox(width: 20),
                          IconButton(
                            iconSize: 40,
                            onPressed: () {
                              context.read<PlayerBloc>().add(PlayNext());
                            },
                            icon: const Icon(Icons.skip_next),
                          ),
                          // ☰ Queue — right of Next
                          const SizedBox(width: 20),
                          IconButton(
                            iconSize: 28,
                            onPressed: () => _showQueueSheet(
                              context,
                              state.queue,
                              state.currentIndex,
                            ),
                            icon: const Icon(Icons.queue_music_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
