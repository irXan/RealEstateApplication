import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:realestate_app/models/inquiry_model.dart';
import 'package:realestate_app/models/message_model.dart';
import 'package:realestate_app/services/notification_sender.dart';

class InquiryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ────────────────────────────────────────────────
  // CREATE OR REUSE INQUIRY
  // ────────────────────────────────────────────────
  Future<String> checkOrCreateInquiry({
    required String propertyId,
    required String propertyTitle,
    required String sellerId,
    required String userId,
    required String firstMessage,
  }) async {
    try {
      final existing = await _firestore
          .collection('inquiries')
          .where('propertyId', isEqualTo: propertyId)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        final inquiryId = existing.docs.first.id;

        await sendMessage(
          inquiryId: inquiryId,
          senderId: userId,
          receiverId: sellerId,
          text: firstMessage,
        );

        return inquiryId;
      }

      return await _createInquiry(
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        sellerId: sellerId,
        userId: userId,
        initialMessage: firstMessage,
      );
    } catch (e, st) {
      debugPrint('🔥 checkOrCreateInquiry ERROR');
      debugPrint(e.toString());
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  // ────────────────────────────────────────────────
  // CREATE NEW INQUIRY
  // ────────────────────────────────────────────────
  Future<String> _createInquiry({
    required String propertyId,
    required String propertyTitle,
    required String sellerId,
    required String userId,
    required String initialMessage,
  }) async {
    final inquiryRef = _firestore.collection('inquiries').doc();
    final now = FieldValue.serverTimestamp();

    await _firestore.runTransaction((tx) async {
      tx.set(inquiryRef, {
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,

        'sellerId': sellerId,
        'userId': userId,

        'lastMessage': initialMessage,
        'lastUpdated': now,
        'createdAt': now,

        'unreadByUser': false,
        'unreadBySeller': true,

        // 🔹 NEW (lifecycle support)
        'status': 'open', // open | completed | cancelled
        'completedAt': null,
      });

      tx.set(inquiryRef.collection('messages').doc(), {
        'text': initialMessage,
        'senderId': userId,
        'receiverId': sellerId,
        'timestamp': now,
        'isDelivered': true,
        'isSeen': false,
      });
    });

    return inquiryRef.id;
  }

  // ────────────────────────────────────────────────
  // SEND MESSAGE
  // ────────────────────────────────────────────────
  Future<void> sendMessage({
    required String inquiryId,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    if (text.trim().isEmpty) return;

    final inquiryRef = _firestore.collection('inquiries').doc(inquiryId);
    final now = FieldValue.serverTimestamp();

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(inquiryRef);
      final data = snap.data()!;

      final userId = data['userId'];
      final sellerId = data['sellerId'];

      final isSenderUser = senderId == userId;
      final isSenderSeller = senderId == sellerId;

      tx.set(inquiryRef.collection('messages').doc(), {
        'text': text,
        'senderId': senderId,
        'receiverId': receiverId,
        'timestamp': now,

        // STATUS
        'isDelivered': true, // reached Firestore = delivered
        'isSeen': false,
      });

      tx.update(inquiryRef, {
        'lastMessage': text,
        'lastUpdated': now,

        'unreadBySeller': isSenderUser,
        'unreadByUser': isSenderSeller,
      });
    });

    await NotificationSender.sendChatPush(
      receiverId: receiverId,
      message: text,
    );
  }

  // ────────────────────────────────────────────────
  // MARK INQUIRY AS COMPLETED (🔒 Rating Unlock Point)
  // ────────────────────────────────────────────────
  Future<void> markInquiryCompleted({required String inquiryId}) async {
    await _firestore.collection('inquiries').doc(inquiryId).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  // ────────────────────────────────────────────────
  // USER CHAT LIST
  // ────────────────────────────────────────────────
  Stream<List<InquiryModel>> userInquiries(String userId) {
    return _firestore
        .collection('inquiries')
        .where('userId', isEqualTo: userId)
        .orderBy('lastUpdated', descending: true)
        .snapshots()
        .map((s) => s.docs.map(InquiryModel.fromDoc).toList());
  }

  // ────────────────────────────────────────────────
  // SELLER CHAT LIST
  // ────────────────────────────────────────────────
  Stream<List<InquiryModel>> sellerInquiries(String sellerId) {
    return _firestore
        .collection('inquiries')
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('lastUpdated', descending: true)
        .snapshots()
        .map((s) => s.docs.map(InquiryModel.fromDoc).toList());
  }

  // ────────────────────────────────────────────────
  // MESSAGES STREAM
  // ────────────────────────────────────────────────
  Stream<List<MessageModel>> messages(String inquiryId) {
    return _firestore
        .collection('inquiries')
        .doc(inquiryId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((s) => s.docs.map(MessageModel.fromDoc).toList());
  }

  // ────────────────────────────────────────────────
  // MARK AS READ
  // ────────────────────────────────────────────────
  Future<void> markAsRead({
    required String inquiryId,
    required bool isSeller,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final messages = await _firestore
        .collection('inquiries')
        .doc(inquiryId)
        .collection('messages')
        .where('receiverId', isEqualTo: uid)
        .get();

    final unseenDocs = messages.docs.where((doc) {
      final seen = doc.data()['isSeen'];
      return seen != true;
    }).toList();

    if (unseenDocs.isNotEmpty) {
      final batch = _firestore.batch();
      for (var doc in unseenDocs) {
        batch.update(doc.reference, {'isSeen': true});
      }
      await batch.commit();
    }

    // Also clear unread badge
    await _firestore.collection('inquiries').doc(inquiryId).update({
      isSeller ? "unreadBySeller" : "unreadByUser": false,
    });
  }

  // ────────────────────────────────────────────────
  // TYPING INDICATOR
  // ────────────────────────────────────────────────
  Future<void> setTyping({
    required String inquiryId,
    required bool isSeller,
    required bool typing,
  }) async {
    await _firestore.collection('inquiries').doc(inquiryId).update({
      isSeller ? "sellerTyping" : "userTyping": typing,
    });
  }

  Stream<bool> typingStream({
    required String inquiryId,
    required bool isSeller,
  }) {
    return _firestore.collection('inquiries').doc(inquiryId).snapshots().map((
      doc,
    ) {
      final data = doc.data()!;
      return isSeller
          ? data["userTyping"] ?? false
          : data["sellerTyping"] ?? false;
    });
  }
}
