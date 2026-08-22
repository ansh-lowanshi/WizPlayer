import 'package:audio_service/audio_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

// Analytics & Core Services
import 'package:wiz_player/analytics/controllers/analytics_controller.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';
import 'package:wiz_player/analytics/services/access_code_service.dart';
import 'package:wiz_player/core/config/theme/app_theme.dart';
import 'package:wiz_player/core/config/theme/bloc/theme_bloc.dart';
import 'package:wiz_player/core/services/audio_handler.dart';
import 'package:wiz_player/firebase_options.dart';

// Data Sources & Repository Implementations
import 'package:wiz_player/data/repo/album_repo_impl.dart';
import 'package:wiz_player/data/repo/artist_repo_impl.dart';
import 'package:wiz_player/data/repo/global_search_repo_impl.dart';
import 'package:wiz_player/data/repo/playlist_repo_impl.dart';
import 'package:wiz_player/data/repo/song_repo_impl.dart';
import 'package:wiz_player/data/sources/album_remote_source.dart';
import 'package:wiz_player/data/sources/artist_remote_source.dart';
import 'package:wiz_player/data/sources/global_search_remote_source.dart';
import 'package:wiz_player/data/sources/playlist_remote_source.dart';
import 'package:wiz_player/data/sources/song_remote_source.dart';

// Domain Repositories
import 'package:wiz_player/domain/repo/album_repo.dart';
import 'package:wiz_player/domain/repo/artist_repo.dart';
import 'package:wiz_player/domain/repo/global_search_repo.dart';
import 'package:wiz_player/domain/repo/playlist_repo.dart';
import 'package:wiz_player/domain/repo/song_repo.dart';

// UI Presentation & BLoCs
import 'package:wiz_player/dashboard/dashboard_shell.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_bloc.dart';
import 'package:wiz_player/presentation/PlaylistTab/bloc/user_playlist_bloc.dart';
import 'package:wiz_player/presentation/access_gate/pages/request_access_page.dart';
import 'package:wiz_player/presentation/albumDetailPage/bloc/album_detail_bloc.dart';
import 'package:wiz_player/presentation/artistDetailPage/bloc/artist_detail_bloc.dart';
import 'package:wiz_player/presentation/homepage/pages/base_page.dart';
import 'package:wiz_player/presentation/playerPage/bloc/player_bloc.dart';
import 'package:wiz_player/presentation/playlistDetailPage.dart/bloc/playlist_detail_bloc.dart';
import 'package:wiz_player/presentation/search/bloc/search_bloc.dart';
import 'package:wiz_player/presentation/splash/pages/splash.dart';

/// Global [WizAudioHandler] singleton initialized during application startup.
///
/// Handles background audio playback, system notification controls, lock screen metadata,
/// and headset control events throughout the application lifecycle.
late final WizAudioHandler audioHandler;

/// Entry point of the WizPlayer application.
///
/// Performs required async initializations:
/// 1. Binds Flutter framework bindings.
/// 2. Loads local environment configurations from [.env].
/// 3. Initializes Firebase services (guarded against duplicate initialization in background isolates).
/// 4. Initializes Hive local storage.
/// 5. Initializes [AudioService] for background media playback controls.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: '.env');

  // Guard against re-initializing Firebase in audio_service background isolates
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // Initialize Hive local storage engine
  await Hive.initFlutter();
  await Hive.openBox('app_storage');

  // Initialize background audio handler service
  audioHandler = await AudioService.init(
    builder: () => WizAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.wizplayer.audio',
      androidNotificationChannelName: 'WizPlayer',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ),
  );

  runApp(ProviderScope(child: MyApp(audioHandler: audioHandler)));
}

/// Root widget of WizPlayer.
///
/// Configures dependencies via [MultiRepositoryProvider], injects BLoC state managers
/// via [MultiBlocProvider], configures theme data, and determines the initial home route.
class MyApp extends StatelessWidget {
  /// Audio handler managing background playback and notification integration.
  final WizAudioHandler audioHandler;

  const MyApp({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SongRepository>(
          create: (_) => SongRepositoryImpl(SongRemoteSource()),
        ),
        RepositoryProvider<AlbumRepository>(
          create: (_) => AlbumRepositoryImpl(AlbumRemoteSource()),
        ),
        RepositoryProvider<ArtistRepository>(
          create: (_) => ArtistRepositoryImpl(ArtistRemoteSource()),
        ),
        RepositoryProvider<PlaylistRepo>(
          create: (_) => PlaylistRepoImpl(PlaylistRemoteSource()),
        ),
        RepositoryProvider<GlobalSearchRepo>(
          create: (_) => GlobalSearchRepoImpl(GlobalSearchRemoteSource()),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<FavoritesBloc>(create: (_) => FavoritesBloc()),
          BlocProvider<UserPlaylistBloc>(create: (_) => UserPlaylistBloc()),
          BlocProvider<SearchBloc>(
            create: (context) => SearchBloc(
              songRepo: context.read<SongRepository>(),
              albumRepo: context.read<AlbumRepository>(),
              artistRepo: context.read<ArtistRepository>(),
              playlistRepo: context.read<PlaylistRepo>(),
              globalSearchRepo: context.read<GlobalSearchRepo>(),
            ),
          ),
          BlocProvider<PlayerBloc>(
            create: (context) {
              final bloc = PlayerBloc(
                context.read<SongRepository>(),
                audioHandler,
                favoritesBloc: context.read<FavoritesBloc>(),
              );
              // Attach analytics listener to PlayerBloc events
              AnalyticsController.instance.attach(bloc);
              return bloc;
            },
          ),
          BlocProvider<AlbumDetailBloc>(
            create: (context) =>
                AlbumDetailBloc(context.read<AlbumRepository>()),
          ),
          BlocProvider<ArtistDetailBloc>(
            create: (context) =>
                ArtistDetailBloc(context.read<ArtistRepository>()),
          ),
          BlocProvider<PlaylistDetailBloc>(
            create: (context) =>
                PlaylistDetailBloc(context.read<PlaylistRepo>()),
          ),
        ],
        child: BlocBuilder<ThemeBloc, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'WizPlayer',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              home: kIsWeb
                  ? const DashboardShell()
                  : const Splash(nextScreen: AccessGateWrapper()),
            );
          },
        ),
      ),
    );
  }
}

/// Access gate wrapper for mobile clients.
///
/// Checks local access credentials on cold start. Listens to user status changes
/// in Firestore, automatically revoking access and returning to [RequestAccessPage]
/// if the user account is deleted by an administrator.
class AccessGateWrapper extends StatefulWidget {
  const AccessGateWrapper({super.key});

  @override
  State<AccessGateWrapper> createState() => _AccessGateWrapperState();
}

class _AccessGateWrapperState extends State<AccessGateWrapper> {
  bool _isGranted = false;
  String? _uid;

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  void _checkAccess() {
    setState(() {
      _isGranted = AccessCodeService.instance.isAccessGranted();
      _uid = AccessCodeService.instance.getUid();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isGranted || _uid == null) {
      return const RequestAccessPage();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active &&
            snapshot.hasData) {
          final userDoc = snapshot.data;
          if (userDoc != null && !userDoc.exists) {
            final wasCreated = AccessCodeService.instance.wasUserDocCreated();

            if (wasCreated) {
              // User document was explicitly created and then deleted by admin — revoke access and reset gate
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await AccessCodeService.instance.revokeAccess();
                if (mounted) {
                  _checkAccess();
                }
              });
            } else {
              // User doc was never created in Firestore (legacy user or initial network error during redeem).
              // Lazily create it now so admin can track them & next check will find it.
              final userName = AccessCodeService.instance.getUserName();
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                try {
                  await AnalyticsRepository.instance.createUserDoc(_uid!, userName);
                  await AccessCodeService.instance.markUserDocCreated();
                } catch (_) {}
              });
            }
          }
        }
        return const HomePage();
      },
    );
  }
}
