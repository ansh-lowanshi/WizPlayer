import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/domain/entities/user_playlist_entity.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_bloc.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_event.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_state.dart';

/// A small icon button that opens a bottom sheet for adding [songId] to a
/// user-created playlist. Works on any page that has [UserPlaylistBloc] above
/// it in the widget tree (it is registered globally in main.dart).
class AddToPlaylistButton extends StatelessWidget {
  final String songId;
  final double size;
  final Color? color;

  const AddToPlaylistButton({
    super.key,
    required this.songId,
    this.size = 22,
    this.color,
  });

  /// Static helper method to show the Add to Playlist bottom sheet directly.
  static void showSheet(BuildContext rootContext, String songId) {
    showModalBottomSheet(
      context: rootContext,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        // Provide the bloc to the sheet's subtree
        return BlocProvider.value(
          value: rootContext.read<UserPlaylistBloc>(),
          child: _AddToPlaylistSheet(
            songId: songId,
            rootContext: rootContext,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showSheet(context, songId),
      child: Icon(
        Icons.playlist_add_rounded,
        size: size,
        color: color ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.white54
                : Colors.black38),
      ),
    );
  }
}

class _AddToPlaylistSheet extends StatefulWidget {
  final String songId;
  final BuildContext rootContext;

  const _AddToPlaylistSheet({
    required this.songId,
    required this.rootContext,
  });

  @override
  State<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<_AddToPlaylistSheet> {
  final _newNameController = TextEditingController();
  bool _showNewField = false;

  @override
  void dispose() {
    _newNameController.dispose();
    super.dispose();
  }

  void _createAndAdd(UserPlaylistBloc bloc) {
    final name = _newNameController.text.trim();
    if (name.isEmpty) return;
    // Create the playlist
    bloc.add(CreateUserPlaylist(name));
    // Wait one frame so the new playlist exists in state, then add the song
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final playlists = bloc.state.playlists;
      if (playlists.isNotEmpty) {
        bloc.add(AddSongToPlaylist(playlists.first.id, widget.songId));
      }
    });
    _newNameController.clear();
    setState(() => _showNewField = false);
    _showToast('Added to "$name"');
    Navigator.pop(context);
  }

  void _addToExisting(UserPlaylistBloc bloc, UserPlaylistEntity playlist) {
    bloc.add(AddSongToPlaylist(playlist.id, widget.songId));
    _showToast(
      bloc.state.isInPlaylist(playlist.id, widget.songId)
          ? '"${playlist.name}" already has this song'
          : 'Added to "${playlist.name}"',
    );
    Navigator.pop(context);
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(widget.rootContext).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<UserPlaylistBloc, UserPlaylistState>(
      builder: (context, state) {
        final bloc = context.read<UserPlaylistBloc>();
        final playlists = state.playlists;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 4),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.playlist_add_rounded,
                        color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    const Text(
                      'Add to Playlist',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // "New Playlist" row
              if (!_showNewField)
                ListTile(
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_rounded,
                        color: AppColors.primary, size: 22),
                  ),
                  title: const Text(
                    'Create New Playlist',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => setState(() => _showNewField = true),
                )
              else
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newNameController,
                          autofocus: true,
                          maxLength: 50,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'Playlist name',
                            counterText: '',
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.primary, width: 1.5),
                            ),
                          ),
                          onSubmitted: (_) => _createAndAdd(bloc),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                        ),
                        onPressed: () => _createAndAdd(bloc),
                        child: const Text('Create'),
                      ),
                    ],
                  ),
                ),

              // Existing playlists
              if (playlists.isNotEmpty) ...[
                const Divider(height: 1),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (context, i) {
                      final pl = playlists[i];
                      final alreadyIn =
                          state.isInPlaylist(pl.id, widget.songId);
                      final gradients = [
                        [
                          const Color(0xFF17C3B2),
                          const Color(0xFF227C9D)
                        ],
                        [
                          const Color(0xFFFE6D73),
                          const Color(0xFFFFCB77)
                        ],
                        [
                          const Color(0xFF8E44AD),
                          const Color(0xFF3498DB)
                        ],
                        [
                          const Color(0xFFF39C12),
                          const Color(0xFFD35400)
                        ],
                        [
                          const Color(0xFF1ABC9C),
                          const Color(0xFF2C3E50)
                        ],
                        [
                          const Color(0xFFE74C3C),
                          const Color(0xFF9B59B6)
                        ],
                      ];
                      final idx = pl.id.codeUnits
                              .fold(0, (a, b) => a + b) %
                          gradients.length;
                      final grad = gradients[idx];

                      return ListTile(
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              colors: grad,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: const Icon(
                            Icons.queue_music_rounded,
                            color: Colors.white54,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          pl.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${pl.songIds.length} song${pl.songIds.length == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ),
                        trailing: alreadyIn
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppColors.primary, size: 22)
                            : Icon(
                                Icons.add_circle_outline_rounded,
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38,
                                size: 22,
                              ),
                        onTap: () => alreadyIn
                            ? null
                            : _addToExisting(bloc, pl),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
