class FavoritesState {
  final Set<String> favoriteIds;

  const FavoritesState({this.favoriteIds = const {}});

  bool isFavorite(String id) => favoriteIds.contains(id);

  FavoritesState copyWith({Set<String>? favoriteIds}) {
    return FavoritesState(
      favoriteIds: favoriteIds ?? this.favoriteIds,
    );
  }
}
