import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/core/services/favorites_songs_service.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_event.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_state.dart';

class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final FavoritesSongsService _service = FavoritesSongsService();

  FavoritesBloc() : super(const FavoritesState()) {
    on<LoadFavorites>(_onLoad);
    on<ToggleFavorite>(_onToggle);

    // Load on creation
    add(LoadFavorites());
  }

  void _onLoad(LoadFavorites event, Emitter<FavoritesState> emit) {
    final ids = _service.getSongs().toSet();
    emit(state.copyWith(favoriteIds: ids));
  }

  void _onToggle(ToggleFavorite event, Emitter<FavoritesState> emit) {
    _service.toggle(event.songId);
    final ids = _service.getSongs().toSet();
    emit(state.copyWith(favoriteIds: ids));
  }
}
