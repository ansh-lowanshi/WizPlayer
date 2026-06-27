abstract class FavoritesEvent {}

/// Toggle favourite status of a song
class ToggleFavorite extends FavoritesEvent {
  final String songId;
  ToggleFavorite(this.songId);
}

/// Load all saved favourite IDs from storage (call on init)
class LoadFavorites extends FavoritesEvent {}
