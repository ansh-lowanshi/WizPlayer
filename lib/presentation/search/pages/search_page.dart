import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:wiz_player/common/appnavigation/app_navigation.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/core/config/theme/bloc/theme_bloc.dart';
import 'package:wiz_player/core/config/theme/bloc/theme_event.dart';
import 'package:wiz_player/core/utils/text_utils.dart';
import 'package:wiz_player/domain/entities/album_entity.dart';
import 'package:wiz_player/domain/entities/artist_entity.dart';
import 'package:wiz_player/domain/entities/global_search_entity.dart';
import 'package:wiz_player/domain/entities/playlist_entity.dart';
import 'package:wiz_player/domain/entities/song_entity.dart';
import 'package:wiz_player/domain/repo/album_repo.dart';
import 'package:wiz_player/domain/repo/artist_repo.dart';
import 'package:wiz_player/domain/repo/playlist_repo.dart';
import 'package:wiz_player/presentation/albumDetailPage/pages/album_detail_page.dart';
import 'package:wiz_player/presentation/albumDetailPage/bloc/album_detail_bloc.dart';
import 'package:wiz_player/presentation/artistDetailPage/bloc/artist_detail_bloc.dart';
import 'package:wiz_player/presentation/artistDetailPage/pages/artist_detail_page.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_event.dart';
import 'package:wiz_player/presentation/playerPage/widgets/mini_player.dart';
import 'package:wiz_player/presentation/playlistDetailPage.dart/bloc/playlist_detail_bloc.dart';
import 'package:wiz_player/presentation/playlistDetailPage.dart/pages/playlist_detail_page.dart';
import 'package:wiz_player/common/widgets/add_to_playlist_button.dart';
import 'package:wiz_player/common/widgets/favorite_button.dart';
import 'package:wiz_player/presentation/search/bloc/search_bloc.dart';
import 'package:wiz_player/presentation/search/bloc/search_evet.dart';
import 'package:wiz_player/presentation/search/bloc/search_state.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String selected = 'All';
  List<String> _recentSearches = [];
  late final Box _box;

  final filters = ['All', 'Songs', 'Artists', 'Albums', 'Playlists'];

  final List<Map<String, dynamic>> _genres = [
    {
      "title": "Bollywood Hits",
      "colors": [const Color(0xFFFE6D73), const Color(0xFFFFCB77)],
      "icon": Icons.music_note_rounded,
    },
    {
      "title": "Punjabi Beats",
      "colors": [const Color(0xFFF39C12), const Color(0xFFD35400)],
      "icon": Icons.star_rounded,
    },
    {
      "title": "Chill Lo-Fi",
      "colors": [const Color(0xFF8E44AD), const Color(0xFF3498DB)],
      "icon": Icons.bedtime_rounded,
    },
    {
      "title": "Pop Hits",
      "colors": [const Color(0xff17C3B2), const Color(0xff227C9D)],
      "icon": Icons.favorite_rounded,
    },
    {
      "title": "Workout Energy",
      "colors": [const Color(0xFFE74C3C), const Color(0xFF9B59B6)],
      "icon": Icons.fitness_center_rounded,
    },
    {
      "title": "Focus & Calm",
      "colors": [const Color(0xFF1ABC9C), const Color(0xFF2C3E50)],
      "icon": Icons.self_improvement_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('app_storage');
    _loadRecentSearches();
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _loadRecentSearches() {
    final list = _box.get('recent_searches');
    if (list != null) {
      setState(() {
        _recentSearches = List<String>.from(list);
      });
    }
  }

  void _saveRecentSearches() {
    _box.put('recent_searches', _recentSearches);
  }

  void _addRecentSearch(String query) {
    if (query.trim().isEmpty) return;
    setState(() {
      _recentSearches.remove(query);
      _recentSearches.insert(0, query);
      if (_recentSearches.length > 8) {
        _recentSearches.removeLast();
      }
      _saveRecentSearches();
    });
  }

  void _deleteRecentSearch(String query) {
    setState(() {
      _recentSearches.remove(query);
      _saveRecentSearches();
    });
  }

  void _clearRecentSearches() {
    setState(() {
      _recentSearches.clear();
      _saveRecentSearches();
    });
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (query.trim().isNotEmpty) {
        context.read<SearchBloc>().add(SearchRequest(query.trim(), selected));
      } else {
        context.read<SearchBloc>().add(ClearSearch());
      }
    });
  }

  void _onSearchSubmitted(String value) {
    if (value.trim().isNotEmpty) {
      _addRecentSearch(value.trim());
      context.read<SearchBloc>().add(SearchRequest(value.trim(), selected));
    }
  }

  String formatDuration(int seconds) {
    final min = seconds ~/ 60;
    final sec = seconds % 60;
    return "$min:${sec.toString().padLeft(2, '0')}";
  }

  bool _isResultsEmpty(SearchState state) {
    if (selected == "All") {
      if (state.globalSearch == null) return true;
      return state.globalSearch!.songs.isEmpty &&
          state.globalSearch!.albums.isEmpty &&
          state.globalSearch!.artists.isEmpty &&
          state.globalSearch!.playlists.isEmpty;
    } else if (selected == "Songs") {
      return state.songs.isEmpty;
    } else if (selected == "Albums") {
      return state.albums.isEmpty;
    } else if (selected == "Artists") {
      return state.artists.isEmpty;
    } else if (selected == "Playlists") {
      return state.playlists.isEmpty;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      // appBar: AppBar(
      //   forceMaterialTransparency: true,
      //   title: Row(
      //     children: [
      //       const Icon(Icons.music_note_outlined, color: AppColors.primary),
      //       const SizedBox(width: 10),
      //       ShaderMask(
      //         shaderCallback: (bounds) => const LinearGradient(
      //           colors: [AppColors.primary, AppColors.blue],
      //           begin: Alignment.centerLeft,
      //           end: Alignment.centerRight,
      //         ).createShader(bounds),
      //         blendMode: BlendMode.srcIn,
      //         child: const Text(
      //           'WizPlayer',
      //           style: TextStyle(fontWeight: FontWeight.w800),
      //         ),
      //       ),
      //     ],
      //   ),
      //   actions: [
      //     IconButton(
      //       onPressed: () {
      //         context.read<ThemeBloc>().add(ToggleTheme());
      //       },
      //       icon: Icon(
      //         isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
      //       ),
      //     ),
      //     const SizedBox(width: 8),
      //   ],
      //   toolbarHeight: 65,
      // ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  // ── REDESIGNED SEARCH INPUT BAR ──────────────────
                  Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withOpacity(0.3)
                              : AppColors.primary.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      onSubmitted: _onSearchSubmitted,
                      keyboardType: TextInputType.text,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Search songs, artists, albums...',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                        prefixIcon: IconButton(
                          onPressed: () {
                            _onSearchSubmitted(_controller.text);
                          },
                          icon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        suffixIcon: _controller.text.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  setState(() {
                                    _controller.clear();
                                  });
                                  context.read<SearchBloc>().add(ClearSearch());
                                },
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  color: Colors.grey,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: isDark
                            ? AppColors.darkgrey.withOpacity(0.6)
                            : AppColors.grey.withOpacity(0.12),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── REDESIGNED CHIPS FILTER ROW ─────────────────
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: filters.map((filter) {
                        final isSelected = selected == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              filter,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white70
                                          : Colors.black87),
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                            checkmarkColor: AppColors.white,
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                selected = filter;
                              });
                              if (_controller.text.trim().isNotEmpty) {
                                context.read<SearchBloc>().add(
                                  SearchRequest(
                                    _controller.text.trim(),
                                    selected,
                                  ),
                                );
                              }
                            },
                            selectedColor: AppColors.primary,
                            backgroundColor: isDark
                                ? Colors.white.withOpacity(0.06)
                                : Colors.black.withOpacity(0.04),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 1,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            elevation: 0,
                            pressElevation: 0,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── DYNAMIC BODY CONTENT ────────────────────────
                  Expanded(
                    child: BlocBuilder<SearchBloc, SearchState>(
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
                          return _buildErrorView(state.error!);
                        }

                        // ── Empty Search Query: Show Explore UI ──
                        if (_controller.text.trim().isEmpty) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildRecentSearchesSection(),
                                const Text(
                                  "Explore Music Genres",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 1.6,
                                      ),
                                  itemCount: _genres.length,
                                  itemBuilder: (context, index) {
                                    final genre = _genres[index];
                                    return MoodCard(
                                      title: genre["title"],
                                      colors: genre["colors"],
                                      icon: genre["icon"],
                                      onTap: () {
                                        _controller.text = genre["title"];
                                        _controller.selection =
                                            TextSelection.fromPosition(
                                              TextPosition(
                                                offset: genre["title"].length,
                                              ),
                                            );
                                        _onSearchSubmitted(genre["title"]);
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        // ── No Results State ──
                        if (_isResultsEmpty(state)) {
                          return _buildNoResultsView();
                        }

                        // ── Search Results Layout: All Tab ──
                        if (selected == "All") {
                          final songs = state.globalSearch?.songs ?? [];
                          final artists = state.globalSearch?.artists ?? [];
                          final albums = state.globalSearch?.albums ?? [];
                          final playlists = state.globalSearch?.playlists ?? [];

                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Best Match
                                if (songs.isNotEmpty)
                                  _buildBestMatchCard(songs.first),

                                // Songs Section
                                if (songs.isNotEmpty) ...[
                                  _buildSectionHeader("Songs", () {
                                    setState(() {
                                      selected = "Songs";
                                    });
                                    _onSearchSubmitted(_controller.text.trim());
                                  }),
                                  const SizedBox(height: 8),
                                  ...songs
                                      .take(3)
                                      .map(
                                        (song) => _buildTrackListItem(
                                          id: song.id,
                                          title: song.title,
                                          subtitle: song.artistName,
                                          imageUrl: song.imageUrl,
                                        ),
                                      ),
                                  const SizedBox(height: 16),
                                ],

                                // Artists Section
                                if (artists.isNotEmpty)
                                  _buildArtistsCarousel(artists),

                                // Albums Section
                                if (albums.isNotEmpty)
                                  _buildAlbumsCarousel(albums),

                                // Playlists Section
                                if (playlists.isNotEmpty)
                                  _buildPlaylistsCarousel(playlists),

                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        // ── Filtered Views: Songs Tab ──
                        if (selected == "Songs" && state.songs.isNotEmpty) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                _buildSongsList(state.songs),
                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        // ── Filtered Views: Artists Tab ──
                        if (selected == "Artists" && state.artists.isNotEmpty) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                _buildArtistsGrid(state.artists),
                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        // ── Filtered Views: Albums Tab ──
                        if (selected == "Albums" && state.albums.isNotEmpty) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                _buildAlbumsGrid(state.albums),
                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        // ── Filtered Views: Playlists Tab ──
                        if (selected == "Playlists" &&
                            state.playlists.isNotEmpty) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                _buildPlaylistsGrid(state.playlists),
                                const SizedBox(height: 100),
                              ],
                            ),
                          );
                        }

                        return const Center(child: Text("Search for music 🎵"));
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // const Align(alignment: Alignment.bottomCenter, child: MiniPlayer()),
        ],
      ),
    );
  }

  // Helper widget to build vertical tracks in "All" view
  Widget _buildTrackListItem({
    required String id,
    required String title,
    required String subtitle,
    required String imageUrl,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () {
        _addRecentSearch(_controller.text.trim());
        context.read<PlayerBloc>().add(LoadSong(id));
      },
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imageUrl,
          width: 50,
          height: 50,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 50,
            height: 50,
            color: Colors.grey[800],
            child: const Icon(Icons.music_note, color: Colors.white54),
          ),
        ),
      ),
      title: Text(
        TextUtils.cleanString(title),
        maxLines: 1,
        style: const TextStyle(
          overflow: TextOverflow.ellipsis,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        TextUtils.cleanString(subtitle),
        maxLines: 1,
        style: const TextStyle(overflow: TextOverflow.ellipsis, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AddToPlaylistButton(songId: id, size: 20),
          const SizedBox(width: 4),
          FavoriteButton(songId: id, size: 20),
          const SizedBox(width: 4),
          Icon(
            Icons.play_arrow_rounded,
            color: AppColors.primary.withOpacity(0.6),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearchesSection() {
    if (_recentSearches.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Searches',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: _clearRecentSearches,
              child: const Text(
                'Clear All',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _recentSearches.map((query) {
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Container(
                  padding: const EdgeInsets.only(
                    left: 12,
                    right: 4,
                    top: 4,
                    bottom: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkgrey
                        : AppColors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          _controller.text = query;
                          _controller.selection = TextSelection.fromPosition(
                            TextPosition(offset: query.length),
                          );
                          _onSearchSubmitted(query);
                        },
                        child: Text(
                          query,
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white.withOpacity(0.9)
                                : Colors.black.withOpacity(0.8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () => _deleteRecentSearch(query),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        splashRadius: 16,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildBestMatchCard(SearchSongItem song) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(title: "Best Match"),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            _addRecentSearch(_controller.text.trim());
            context.read<PlayerBloc>().add(LoadSong(song.id));
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.15),
                  AppColors.blue.withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    song.imageUrl,
                    width: 75,
                    height: 75,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 75,
                      height: 75,
                      color: Colors.grey[800],
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          "SONG",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        TextUtils.cleanString(song.title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        TextUtils.cleanString(song.artistName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white60
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SectionTitle(title: title),
        GestureDetector(
          onTap: onSeeAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 2),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 8,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArtistsCarousel(List<SearchArtistItem> artists) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Artists", () {
          setState(() {
            selected = "Artists";
          });
          _onSearchSubmitted(_controller.text.trim());
        }),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: artists.length,
            itemBuilder: (context, index) {
              final artist = artists[index];
              final ringColors = [
                AppColors.primary,
                AppColors.pink,
                AppColors.blue,
                AppColors.cream,
              ];
              final ringColor = ringColors[index % ringColors.length];

              return GestureDetector(
                onTap: () {
                  _addRecentSearch(_controller.text.trim());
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
                  width: 90,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [ringColor, ringColor.withOpacity(0.4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: buildSafeArtistImage(artist.imageUrl, size: 65),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        TextUtils.cleanString(artist.title),
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildAlbumsCarousel(List<SearchAlbumItem> albums) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Albums", () {
          setState(() {
            selected = "Albums";
          });
          _onSearchSubmitted(_controller.text.trim());
        }),
        const SizedBox(height: 12),
        SizedBox(
          height: 165,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: albums.length,
            itemBuilder: (context, index) {
              final album = albums[index];
              return GestureDetector(
                onTap: () {
                  _addRecentSearch(_controller.text.trim());
                  AppNavigation.push(
                    context,
                    BlocProvider(
                      create: (context) =>
                          AlbumDetailBloc(context.read<AlbumRepository>()),
                      child: AlbumDetailPage(albumId: album.id),
                    ),
                  );
                },
                child: Container(
                  width: 105,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            album.imageUrl,
                            width: 105,
                            height: 105,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 105,
                              height: 105,
                              color: Colors.grey[800],
                              child: const Icon(
                                Icons.album,
                                color: Colors.white54,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        TextUtils.cleanString(album.title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TextUtils.cleanString(album.artistName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white54
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPlaylistsCarousel(List<SearchPlaylistItem> playlists) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Playlists", () {
          setState(() {
            selected = "Playlists";
          });
          _onSearchSubmitted(_controller.text.trim());
        }),
        const SizedBox(height: 12),
        SizedBox(
          height: 165,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: playlists.length,
            itemBuilder: (context, index) {
              final playlist = playlists[index];
              return GestureDetector(
                onTap: () {
                  _addRecentSearch(_controller.text.trim());
                  AppNavigation.push(
                    context,
                    BlocProvider(
                      create: (context) =>
                          PlaylistDetailBloc(context.read<PlaylistRepo>()),
                      child: PlaylistDetailPage(
                        playlistId: playlist.id,
                        limit: '40',
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 105,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            playlist.imageURL,
                            width: 105,
                            height: 105,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 105,
                              height: 105,
                              color: Colors.grey[800],
                              child: const Icon(
                                Icons.playlist_play_rounded,
                                color: Colors.white54,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        TextUtils.cleanString(playlist.title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TextUtils.cleanString(playlist.description),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white54
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSongsList(List<SongEntity> songs) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return GestureDetector(
          onTap: () {
            _addRecentSearch(_controller.text.trim());
            context.read<PlayerBloc>().add(LoadSong(song.id));
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.03)
                  : Colors.black.withOpacity(0.02),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    "${index + 1}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    song.imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TextUtils.cleanString(song.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        TextUtils.cleanString(song.artistName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatDuration(song.duration),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(width: 4),
                AddToPlaylistButton(songId: song.id, size: 20),
                const SizedBox(width: 4),
                FavoriteButton(songId: song.id, size: 20),
                const SizedBox(width: 4),
                Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.primary.withOpacity(0.8),
                  size: 20,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistsGrid(List<ArtistEntity> artists) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.95,
      ),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artist = artists[index];
        final ringColors = [
          AppColors.primary,
          AppColors.pink,
          AppColors.blue,
          AppColors.cream,
        ];
        final random = Random();
        final ringColor = ringColors[random.nextInt(ringColors.length)];

        return GestureDetector(
          onTap: () {
            _addRecentSearch(_controller.text.trim());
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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkgrey.withOpacity(0.25)
                  : AppColors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.04),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [ringColor, ringColor.withOpacity(0.4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: buildSafeArtistImage(artist.imageUrl, size: 90),
                ),
                const SizedBox(height: 12),
                Text(
                  TextUtils.cleanString(artist.name),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlbumsGrid(List<AlbumEntity> albums) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.74,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        return GestureDetector(
          onTap: () {
            _addRecentSearch(_controller.text.trim());
            AppNavigation.push(
              context,
              BlocProvider(
                create: (context) =>
                    AlbumDetailBloc(context.read<AlbumRepository>()),
                child: AlbumDetailPage(albumId: album.id),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkgrey.withOpacity(0.25)
                  : AppColors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.04),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        album.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey[800],
                          child: const Icon(
                            Icons.album,
                            color: Colors.white54,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  TextUtils.cleanString(album.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  TextUtils.cleanString(album.artistName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                if (album.year > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    "${album.year}",
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaylistsGrid(List<PlayListEntity> playlists) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.76,
      ),
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return GestureDetector(
          onTap: () {
            _addRecentSearch(_controller.text.trim());
            AppNavigation.push(
              context,
              BlocProvider(
                create: (context) =>
                    PlaylistDetailBloc(context.read<PlaylistRepo>()),
                child: PlaylistDetailPage(
                  playlistId: playlist.id,
                  limit: playlist.songCount.toString(),
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkgrey.withOpacity(0.25)
                  : AppColors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.04),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        playlist.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey[800],
                          child: const Icon(
                            Icons.playlist_play,
                            color: Colors.white54,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  TextUtils.cleanString(playlist.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                if (playlist.songCount != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    "${playlist.songCount} Songs",
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorView(String errorMessage) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.pink.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: AppColors.pink,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Oops! Search Failed",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Text(
            //   errorMessage,
            //   textAlign: TextAlign.center,
            //   style: const TextStyle(color: Colors.grey, fontSize: 14),
            // ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                _onSearchSubmitted(_controller.text.trim());
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            const Text(
              "No Results Found",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "We couldn't find any results for \"${_controller.text.trim()}\". Try searching for something else.",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

Widget buildSafeArtistImage(String url, {double size = 65}) {
  if (url.contains('artist-default') || url.contains('jiosaavn.com/_i')) {
    return CircleAvatar(
      radius: size / 2,
      child: Icon(Icons.person, size: size * 0.5),
    );
  }

  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 6,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: ClipOval(
      child: Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            color: Colors.grey[300],
            child: Icon(
              Icons.person,
              color: Colors.grey[600],
              size: size * 0.5,
            ),
          );
        },
      ),
    ),
  );
}

class MoodCard extends StatelessWidget {
  final String title;
  final List<Color> colors;
  final IconData icon;
  final VoidCallback onTap;

  const MoodCard({
    super.key,
    required this.title,
    required this.colors,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.antiAlias,
          children: [
            Positioned(
              right: -15,
              bottom: -15,
              child: Transform.rotate(
                angle: -0.2,
                child: Icon(
                  icon,
                  size: 80,
                  color: Colors.white.withOpacity(0.18),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
