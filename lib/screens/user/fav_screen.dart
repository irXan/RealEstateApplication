import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:realestate_app/services/fav_service.dart';
import '../../models/property_model.dart';

class FavoritesScreen extends StatelessWidget {
  FavoritesScreen({super.key});

  final FavoriteService service = FavoriteService();

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => _handleBack(context),
        ),
      ),
      body: StreamBuilder<List<String>>(
        stream: service.getFavoriteIds(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final ids = snapshot.data!;
          if (ids.isEmpty) {
            return const Center(child: Text('No favorites yet'));
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('properties')
                .where(FieldPath.documentId, whereIn: ids)
                .snapshots(),
            builder: (context, propSnap) {
              if (!propSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final properties = propSnap.data!.docs
                  .map((doc) => Property.fromFirestore(doc))
                  .toList();

              return ListView.builder(
                itemCount: properties.length,
                itemBuilder: (context, i) {
                  final p = properties[i];
                  return ListTile(
                    title: Text(p.title),
                    subtitle: Text(p.location),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        service.removeFromFavorites(p.id!);
                      },
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/property-details',
                        arguments: {'property': p},
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
