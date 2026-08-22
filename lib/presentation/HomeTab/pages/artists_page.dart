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

class ArtistsPage extends StatefulWidget {
  const ArtistsPage({super.key});

  @override
  State<ArtistsPage> createState() => _ArtistsPageState();
}

class _ArtistsPageState extends State<ArtistsPage> {
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  List<_ArtistInfo> artists = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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
      try {
        final SongEntity song = await repo.serchSongById(id);
        final artistName = song.artistName.split(',').first.trim();
        if (seenNames.contains(artistName)) continue;
        seenNames.add(artistName);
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
            loaded.add(_ArtistInfo(id: '', name: artistName, imageUrl: song.imageUrl));
          }
        } catch (_) {
          loaded.add(_ArtistInfo(id: '', name: artistName, imageUrl: song.imageUrl));
        }
      } catch (_) {}
    }

    if (mounted) setState(() { artists = loaded; loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final ringColors = [
      AppColors.primary, AppColors.pink, AppColors.blue, AppColors.cream,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Artists')),
      body: loading
          ? Center(
              child: LoadingAnimationWidget.staggeredDotsWave(
                color: AppColors.primary, size: 50))
          : artists.isEmpty
              ? const Center(child: Text('Play some songs to discover artists'))
              : GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 20,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: artists.length,
                  itemBuilder: (context, index) {
                    final artist = artists[index];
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [ringColor, ringColor.withValues(alpha: 0.3)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            padding: const EdgeInsets.all(3),
                            child: ClipOval(
                              child: Image.network(
                                artist.imageUrl,
                                width: 88,
                                height: 88,
                                fit: BoxFit.cover,
                                errorBuilder: (context, _, _) => Container(
                                  width: 88, height: 88,
                                  color: ringColor.withValues(alpha: 0.2),
                                  child: Center(
                                    child: Text(
                                      artist.name.isNotEmpty ? artist.name[0].toUpperCase() : '?',
                                      style: TextStyle(fontSize: 30,
                                        fontWeight: FontWeight.bold, color: ringColor)))),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            artist.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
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