import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:realestate_app/models/inquiry_model.dart';
import 'package:realestate_app/screens/common/chat_screen.dart';
import 'package:realestate_app/services/inquiry_service.dart';
import 'package:realestate_app/widgets/chat/chat_list_item.dart';

class ChatListScreen extends StatelessWidget {
  final bool isSeller;

  const ChatListScreen({super.key, required this.isSeller});

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  void _handleBack(BuildContext context) {
    if (isSeller) {
      Navigator.pushNamed(
        context,
        '/seller-dashboard',
        arguments: {'sellerId': _currentUserId},
      );
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final inquiryService = InquiryService();

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    final stream = isSeller
        ? inquiryService.sellerInquiries(user.uid)
        : inquiryService.userInquiries(user.uid);

    return StreamBuilder<List<InquiryModel>>(
      stream: stream,
      builder: (context, snapshot) {
        final chats = snapshot.data ?? [];

        final unreadCount = chats.where((inquiry) {
          return isSeller
              ? inquiry.unreadBySeller == true
              : inquiry.unreadByUser == true;
        }).length;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Text('Messages'),
                const SizedBox(width: 8),
                if (unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new),
              onPressed: () => _handleBack(context),
            ),
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                debugPrint('🔥 CHAT LIST ERROR');
                debugPrint(snapshot.error.toString());

                return const Center(
                  child: Text(
                    'Firestore index required.\nCheck DEBUG console.',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              if (chats.isEmpty) {
                return const Center(child: Text('No chats yet'));
              }

              return ListView.builder(
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final inquiry = chats[index];

                  final otherUserId = isSeller
                      ? inquiry.userId
                      : inquiry.sellerId;

                  final unread = isSeller
                      ? inquiry.unreadBySeller
                      : inquiry.unreadByUser;

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection(isSeller ? 'users' : 'sellers')
                        .doc(otherUserId)
                        .snapshots(),
                    builder: (context, userSnap) {
                      if (!userSnap.hasData) {
                        return const SizedBox.shrink();
                      }

                      final userData =
                          userSnap.data!.data() as Map<String, dynamic>?;

                      final username = userData?['username'] ?? 'User';
                      final profileImage = userData?['profileImage'];

                      return ChatListItem(
                        id: inquiry.id,
                        title: username,
                        avatarUrl: profileImage,
                        subtitle: inquiry.lastMessage,
                        lastMessage: inquiry.lastMessage,
                        timestamp: inquiry.lastUpdated,
                        isUnread: unread,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                inquiryId: inquiry.id,
                                currentUserId: user.uid,
                                otherUserId: otherUserId,
                                isSeller: isSeller,
                              ),
                            ),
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
      },
    );
  }
}
