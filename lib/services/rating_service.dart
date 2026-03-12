import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class RatingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ────────────────────────────────────────────────
  // SUBMIT RATING (ONE PER INQUIRY)
  // ────────────────────────────────────────────────
  Future<void> submitRating({
    required String inquiryId,
    required String sellerId,
    required String userId,
    required int rating,
  }) async {
    try {
      if (rating < 1 || rating > 5) {
        throw Exception("Rating must be between 1 and 5");
      }

      final inquiryRef = _firestore.collection('inquiries').doc(inquiryId);
      final ratingRef = _firestore.collection('ratings').doc(inquiryId);
      final sellerRef = _firestore.collection('sellers').doc(sellerId);

      await _firestore.runTransaction((tx) async {
        // 1️⃣ READ inquiry
        final inquirySnap = await tx.get(inquiryRef);
        if (!inquirySnap.exists) {
          throw Exception("Inquiry not found");
        }

        final inquiryData = inquirySnap.data() as Map<String, dynamic>;

        if (inquiryData['status'] != 'completed') {
          throw Exception("Inquiry not completed");
        }

        // 2️⃣ READ rating (prevent double)
        final ratingSnap = await tx.get(ratingRef);
        if (ratingSnap.exists) {
          throw Exception("Rating already submitted");
        }

        // 3️⃣ READ seller BEFORE any write ✅
        final sellerSnap = await tx.get(sellerRef);
        final sellerData = sellerSnap.data();

        final int currentSum = (sellerData?['ratingSum'] as num?)?.toInt() ?? 0;
        final int currentCount =
            (sellerData?['ratingCount'] as num?)?.toInt() ?? 0;

        final int newSum = currentSum + rating;
        final int newCount = currentCount + 1;
        final double newAverage = newSum / newCount;

        // 4️⃣ WRITE rating
        tx.set(ratingRef, {
          'inquiryId': inquiryId,
          'sellerId': sellerId,
          'userId': userId,
          'rating': rating,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // 5️⃣ WRITE seller aggregates
        tx.set(sellerRef, {
          'ratingSum': newSum,
          'ratingCount': newCount,
          'averageRating': double.parse(newAverage.toStringAsFixed(1)),
        }, SetOptions(merge: true));
      });
    } catch (e, st) {
      debugPrint("🔥 submitRating ERROR");
      debugPrint(e.toString());
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  // ────────────────────────────────────────────────
  // CHECK IF USER ALREADY RATED
  // ────────────────────────────────────────────────
  Future<bool> hasUserRated(String inquiryId) async {
    final doc = await _firestore.collection('ratings').doc(inquiryId).get();
    return doc.exists;
  }

  // ────────────────────────────────────────────────
  // SELLER AVERAGE RATING (OPTIONAL STREAM)
  // ────────────────────────────────────────────────
  Stream<double> sellerAverageRating(String sellerId) {
    return _firestore
        .collection('ratings')
        .where('sellerId', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return 0.0;

          final total = snapshot.docs.fold<int>(
            0,
            (sum, doc) => sum + (doc['rating'] as int),
          );

          return total / snapshot.docs.length;
        });
  }

  // ────────────────────────────────────────────────
  // SELLER TOTAL RATINGS COUNT
  // ────────────────────────────────────────────────
  Stream<int> sellerRatingsCount(String sellerId) {
    return _firestore
        .collection('ratings')
        .where('sellerId', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }
}
