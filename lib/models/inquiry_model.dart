import 'package:cloud_firestore/cloud_firestore.dart';

class InquiryModel {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String sellerId;
  final String userId;
  final String lastMessage;
  final DateTime? lastUpdated;
  final bool unreadByUser;
  final bool unreadBySeller;
  final DateTime createdAt;

  // 🔹 NEW (for rating + lifecycle)
  final String status; // open | completed | cancelled
  final DateTime? completedAt;

  InquiryModel({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.sellerId,
    required this.userId,
    required this.lastMessage,
    required this.lastUpdated,
    required this.unreadByUser,
    required this.unreadBySeller,
    required this.createdAt,

    // 🔹 NEW
    required this.status,
    required this.completedAt,
  });

  factory InquiryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return InquiryModel(
      id: doc.id,
      propertyId: data['propertyId'] ?? '',
      propertyTitle: data['propertyTitle'] ?? '',
      sellerId: data['sellerId'] ?? '',
      userId: data['userId'] ?? '',
      lastMessage: data['lastMessage'] ?? '',
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate(),
      unreadByUser: data['unreadByUser'] ?? false,
      unreadBySeller: data['unreadBySeller'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),

      // 🔹 NEW (safe defaults for old data)
      status: data['status'] ?? 'open',
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }
}
