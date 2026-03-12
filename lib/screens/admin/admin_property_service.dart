import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class AdminPropertyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Fetch all properties with optional filters
  Stream<List<Map<String, dynamic>>> getAllProperties({
    String? status,
    String? sellerId,
    int limit = 20,
  }) {
    Query query = _firestore
        .collection('properties')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    if (sellerId != null) {
      query = query.where('sellerId', isEqualTo: sellerId);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
    );
  }

  // Get property by ID
  Future<Map<String, dynamic>?> getPropertyById(String propertyId) async {
    final doc = await _firestore.collection('properties').doc(propertyId).get();
    if (doc.exists) {
      return {'id': doc.id, ...doc.data() as Map<String, dynamic>};
    }
    return null;
  }

  // Update property status (approve/reject/block)
  Future<void> updatePropertyStatus(
    String propertyId, {
    required String status,
    String? rejectionReason,
  }) async {
    final updateData = {
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (rejectionReason != null) {
      updateData['rejectionReason'] = rejectionReason;
    }

    await _firestore
        .collection('properties')
        .doc(propertyId)
        .update(updateData);
  }

  // Delete a property
  Future<void> deleteProperty(String propertyId) async {
    // First delete the property document
    await _firestore.collection('properties').doc(propertyId).delete();

    // Then delete associated images from storage
    // Note: This assumes images are stored in a folder named after the property ID
    try {
      final storageRef = _storage.ref().child('properties/$propertyId');
      await storageRef.listAll().then((result) async {
        for (final ref in result.items) {
          await ref.delete();
        }
      });
    } catch (e) {
      debugPrint('Error deleting property images: $e');
    }
  }

  // Get properties by status
  Stream<List<Map<String, dynamic>>> getPropertiesByStatus(String status) {
    return _firestore
        .collection('properties')
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get properties by seller
  Stream<List<Map<String, dynamic>>> getPropertiesBySeller(String sellerId) {
    return _firestore
        .collection('properties')
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get property counts by status
  Future<Map<String, int>> getPropertyCounts() async {
    final counts = <String, int>{
      'pending': 0,
      'approved': 0,
      'rejected': 0,
      'blocked': 0,
      'total': 0,
    };

    final snapshot = await _firestore.collection('properties').get();
    final properties = snapshot.docs;

    for (final doc in properties) {
      final status = doc.get('status') as String? ?? 'pending';
      counts[status] = (counts[status] ?? 0) + 1;
      counts['total'] = (counts['total'] ?? 0) + 1;
    }

    return counts;
  }
}
