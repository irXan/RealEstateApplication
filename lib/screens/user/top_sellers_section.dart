import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TopSellersSection extends StatelessWidget {
  const TopSellersSection({super.key});

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('sellers')
        .where('ratingCount', isGreaterThanOrEqualTo: 3)
        .orderBy('ratingCount', descending: true)
        .orderBy('averageRating', descending: true)
        .limit(10);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text('Top Sellers'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No top sellers yet',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final sellers = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sellers.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = sellers[index].data() as Map<String, dynamic>;

              final username = data['username'] ?? 'Seller';
              final avgRating = (data['averageRating'] ?? 0).toDouble();
              final ratingCount = data['ratingCount'] ?? 0;
              final profileImage = data['profileImage'];

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: profileImage != null
                        ? NetworkImage(profileImage)
                        : null,
                    child: profileImage == null
                        ? Text(username[0].toUpperCase())
                        : null,
                  ),
                  title: Text(
                    username,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Row(
                    children: [
                      _Stars(rating: avgRating),
                      const SizedBox(width: 8),
                      Text(
                        '($ratingCount)',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final double rating;

  const _Stars({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        return Icon(
          Icons.star,
          size: 16,
          color: rating >= starIndex ? Colors.amber : Colors.grey.shade400,
        );
      }),
    );
  }
}
