import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_bloc.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_event.dart';
import 'package:wiz_player/presentation/FavouriteTab/bloc/favorites_state.dart';

/// A heart icon button that reflects and toggles the favourite state for [songId].
class FavoriteButton extends StatelessWidget {
  final String songId;
  final double size;
  final Color? activeColor;
  final Color? inactiveColor;

  const FavoriteButton({
    super.key,
    required this.songId,
    this.size = 24,
    this.activeColor,
    this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoritesBloc, FavoritesState>(
      buildWhen: (prev, curr) =>
          prev.isFavorite(songId) != curr.isFavorite(songId),
      builder: (context, state) {
        final isFav = state.isFavorite(songId);
        final active = activeColor ?? const Color(0xFFFE6D73); // AppColors.pink
        final inactive =
            inactiveColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.white54
                : Colors.black38);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () =>
              context.read<FavoritesBloc>().add(ToggleFavorite(songId)),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(isFav),
              color: isFav ? active : inactive,
              size: size,
            ),
          ),
        );
      },
    );
  }
}
