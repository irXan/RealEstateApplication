import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:realestate_app/screens/common/chat_screen.dart';
import 'package:realestate_app/services/inquiry_service.dart';

class ContactSellerButton extends StatefulWidget {
  final String propertyId;
  final String sellerId;
  final String propertyTitle;

  const ContactSellerButton({
    super.key,
    required this.propertyId,
    required this.sellerId,
    required this.propertyTitle,
  });

  @override
  State<ContactSellerButton> createState() => _ContactSellerButtonState();
}

class _ContactSellerButtonState extends State<ContactSellerButton> {
  final InquiryService _inquiryService = InquiryService();
  final TextEditingController _messageController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  Future<void> _startChat() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // final firestore = FirebaseFirestore.instance;

      // // ✅ FETCH REAL USERNAME
      // final userDoc = await firestore
      //     .collection('users')
      //     .doc(currentUser.uid)
      //     .get();
      // final userName = userDoc.data()?['username'] ?? 'Unknown User';

      // // ✅ FETCH REAL SELLER NAME
      // final sellerDoc = await firestore
      //     .collection('sellers')
      //     .doc(widget.sellerId)
      //     .get();
      // final sellerName = sellerDoc.data()?['username'] ?? 'Unknown Seller';

      final inquiryId = await _inquiryService.checkOrCreateInquiry(
        propertyId: widget.propertyId,
        propertyTitle: widget.propertyTitle,
        sellerId: widget.sellerId,
        userId: currentUser.uid,
        firstMessage: message,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            inquiryId: inquiryId,
            currentUserId: currentUser.uid,
            otherUserId: widget.sellerId,
            isSeller: false,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _messageController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Write your message to the seller...',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isLoading ? null : _startChat,
            child: _isLoading
                ? const CircularProgressIndicator()
                : const Text('Send Message'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}
