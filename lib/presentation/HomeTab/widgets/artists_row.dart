import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/services/recently_played_service.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/artist_repo.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';
import 'package:wiz_player/presentation/artistDetailPage/bloc/artist_detail_bloc.dart';
import 'package:wiz_player/presentation/artistDetailPage/pages/artist_detail_page.dart';

class ArtistsRow extends StatefulWidget {
  const ArtistsRow({super.key});

  @override
  State<ArtistsRow> createState() => _ArtistsRowState();
}

class _ArtistsRowState extends State<ArtistsRow> {
  final RecentlyPlayedService _recentService = RecentlyPlayedService();

  // Map of artistName -> {imageUrl, id}
  List<_ArtistInfo> artists = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadArtists();
  }

  @override
  void didUpdateWidget(covariant ArtistsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadArtists();
  }

  Future<void> _loadArtists() async {
    final ids = _recentService.getSongs();
    final repo = context.read<SongRepository>();
    final artistRepo = context.read<ArtistRepository>();

    if (ids.isEmpty) {
      if (mounted) setState(() => loading = false);
      return;
    }

    final seenNames = <String>{};
    final loaded = <_ArtistInfo>[];

    for (final id in ids) {
      if (loaded.length >= 8) break;
      try {
        final SongEntity song = await repo.serchSongById(id);
        final artistName = song.artistName.split(',').first.trim();

        if (seenNames.contains(artistName)) continue;
        seenNames.add(artistName);

        // Try to find artist via search to get their ID + proper image
        try {
          final results = await artistRepo.searchArtists(artistName, limit: 1);
          if (results.isNotEmpty) {
            final artist = results.first;
            loaded.add(_ArtistInfo(
              id: artist.id,
              name: artistName,
              imageUrl: artist.imageUrl.isNotEmpty ? artist.imageUrl : song.imageUrl,
            ));
          } else {
            // Fallback: use song image and empty id
            loaded.add(_ArtistInfo(
              id: '',
              name: artistName,
              imageUrl: song.imageUrl,
            ));
          }
        } catch (_) {
          loaded.add(_ArtistInfo(
            id: '',
            name: artistName,
            imageUrl: song.imageUrl,
          ));
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        artists = loaded;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return SizedBox(
        height: 110,
        child: Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: AppColors.primary,
            size: 40,
          ),
        ),
      );
    }

    if (artists.isEmpty) {
      return _EmptyArtists();
    }

    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];

          // Gradient ring colors cycling
          final ringColors = [
            AppColors.primary,
            AppColors.pink,
            AppColors.blue,
            AppColors.cream,
          ];
          final ringColor = ringColors[index % ringColors.length];

          return GestureDetector(
            onTap: () {
              if (artist.id.isEmpty) return;
              AppNavigation.push(
                context,
                BlocProvider(
                  create: (context) =>
                      ArtistDetailBloc(context.read<ArtistRepository>()),
                  child: ArtistDetailPage(artistId: artist.id),
                ),
              );
            },
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Circular avatar with gradient ring
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          ringColor,
                          ringColor.withValues(alpha: 0.4),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(2.5),
                    child: ClipOval(
                      child: Image.network(
                        artist.imageUrl,
                        width: 67,
                        height: 67,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, _) => Container(
                          color: ringColor.withValues(alpha: 0.2),
                          child: Center(
                            child: Text(
                              artist.name.isNotEmpty
                                  ? artist.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: ringColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 7),

                  Text(
                    artist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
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

class _ArtistInfo {
  final String id;
  final String name;
  final String imageUrl;

  _ArtistInfo({required this.id, required this.name, required this.imageUrl});
}

class _EmptyArtists extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 90,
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
              Icons.person_outline_rounded,
              color: AppColors.primary.withValues(alpha: 0.5),
              size: 32,
            ),
            const SizedBox(height: 6),
            Text(
              'Play some songs to discover artists',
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
