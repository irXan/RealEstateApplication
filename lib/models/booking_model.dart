import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String? id;
  final String propertyId;
  final String propertyTitle;
  final String? propertyImage;
  final String sellerId;
  final String buyerId;
  final String buyerName;
  final String buyerEmail;
  final String buyerPhone;
  final DateTime moveInDate;
  final String plan;
  final int? months;
  final bool isPermanent;
  final String status;
  final DateTime? createdAt;

  const BookingModel({
    this.id,
    required this.propertyId,
    required this.propertyTitle,
    this.propertyImage,
    required this.sellerId,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.buyerPhone,
    required this.moveInDate,
    required this.plan,
    required this.months,
    required this.isPermanent,
    this.status = 'confirmed',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'propertyImage': propertyImage,
      'sellerId': sellerId,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'buyerEmail': buyerEmail,
      'buyerPhone': buyerPhone,
      'moveInDate': Timestamp.fromDate(moveInDate),
      'plan': plan,
      'months': months,
      'isPermanent': isPermanent,
      'status': status,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
