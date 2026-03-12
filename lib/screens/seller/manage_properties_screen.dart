import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/property_model.dart';
import 'seller_property_card.dart';

class ManagePropertiesScreen extends StatefulWidget {
  const ManagePropertiesScreen({super.key});

  @override
  State<ManagePropertiesScreen> createState() => _ManagePropertiesScreenState();
}

class _ManagePropertiesScreenState extends State<ManagePropertiesScreen> {
  String? get _sellerId => FirebaseAuth.instance.currentUser?.uid;

  Future<void> _deleteProperty(BuildContext context, String? propertyId) async {
    if (propertyId == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('properties')
          .doc(propertyId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Property deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting property: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sid = _sellerId;

    if (sid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Properties')),
        body: Center(
          child: Text('No seller logged in', style: GoogleFonts.poppins()),
        ),
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('properties')
        .where('sellerId', isEqualTo: sid)
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Properties'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pushNamed(
            context,
            '/seller-dashboard',
            arguments: {'sellerId': _sellerId},
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading properties: ${snapshot.error}',
                style: GoogleFonts.poppins(color: Colors.red),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No properties found. Tap + to add one.',
                style: GoogleFonts.poppins(color: Colors.grey[700]),
              ),
            );
          }

          final properties = docs.map((d) {
            final data = d.data();
            return Property(
              id: d.id,
              title: data['title'] ?? '',
              description: data['description'] ?? '',
              price: (data['price'] is num)
                  ? (data['price'] as num).toDouble()
                  : double.tryParse('${data['price'] ?? 0}') ?? 0.0,
              location: data['location'] ?? '',
              bedrooms: (data['bedrooms'] is num)
                  ? (data['bedrooms'] as num).toInt()
                  : int.tryParse('${data['bedrooms'] ?? 0}') ?? 0,
              bathrooms: (data['bathrooms'] is num)
                  ? (data['bathrooms'] as num).toInt()
                  : int.tryParse('${data['bathrooms'] ?? 0}') ?? 0,
              area: (data['area'] is num)
                  ? (data['area'] as num).toDouble()
                  : double.tryParse('${data['area'] ?? 0}') ?? 0.0,
              propertyType: data['propertyType'] ?? '',
              imageUrls: (data['imageUrls'] is List)
                  ? List<String>.from(data['imageUrls'])
                  : ['https://picsum.photos/400/300'],
              sellerId: data['sellerId'] ?? '',
              status: data['status'] ?? 'For Sale',
              createdAt: (data['createdAt'] is Timestamp)
                  ? (data['createdAt'] as Timestamp).toDate()
                  : null,
              rating: (data['rating'] is num)
                  ? (data['rating'] as num).toDouble()
                  : 0.0,
            );
          }).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: properties.length,
            itemBuilder: (context, idx) {
              final property = properties[idx];

              return SellerPropertyCard(
                property: property,
                onDelete: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Confirm Delete'),
                      content: Text(
                        'Are you sure you want to delete "${property.title}"?',
                        style: GoogleFonts.poppins(),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    await _deleteProperty(context, property.id);
                  }
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(
          context,
          '/add-property',
          arguments: {'sellerId': _sellerId},
        ),
        backgroundColor: const Color(0xFF02AA99),
        child: const Icon(Icons.add, size: 28, color: Colors.white),
      ),
    );
  }
}
