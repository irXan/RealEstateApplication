import 'package:flutter/material.dart';
import 'package:realestate_app/services/fav_service.dart';

class FavoriteButton extends StatelessWidget {
  final String propertyId;
  final FavoriteService service = FavoriteService();

  FavoriteButton({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: service.isFavorite(propertyId),
      builder: (context, snapshot) {
        final isFav = snapshot.data ?? false;

        return IconButton(
          icon: Icon(
            isFav ? Icons.favorite : Icons.favorite_border,
            color: isFav ? Colors.red : Colors.grey,
          ),
          onPressed: () {
            if (isFav) {
              service.removeFromFavorites(propertyId);
            } else {
              service.addToFavorites(propertyId);
            }
          },
        );
      },
    );
  }
}
