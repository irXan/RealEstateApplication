import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:realestate_app/models/message_model.dart';
import 'package:realestate_app/providers/chat_provider.dart';
import 'package:realestate_app/widgets/chat/message_bubble.dart';
import 'package:realestate_app/widgets/chat/message_input.dart';
import 'package:realestate_app/services/inquiry_service.dart';
import 'package:realestate_app/services/rating_service.dart';

class ChatScreen extends StatefulWidget {
  final String inquiryId;
  final String currentUserId;
  final String otherUserId;
  final bool isSeller;

  const ChatScreen({
    super.key,
    required this.inquiryId,
    required this.currentUserId,
    required this.otherUserId,
    required this.isSeller,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final RatingService _ratingService = RatingService();
  final InquiryService _inquiryService = InquiryService();
  late ChatProvider _provider;
  late DatabaseReference _presenceRef;
  bool _isMarkingRead = false;

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<ChatProvider>(context, listen: false);

    _presenceRef = FirebaseDatabase.instance.ref(
      "presence/${widget.otherUserId}",
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.markAsRead(
        inquiryId: widget.inquiryId,
        isSeller: widget.isSeller,
      );
    });
  }

  @override
  void dispose() {
    _provider.setTyping(widget.inquiryId, widget.isSeller, false);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    _provider.setTyping(widget.inquiryId, widget.isSeller, false);
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final ok = await _provider.sendMessage(
      inquiryId: widget.inquiryId,
      senderId: widget.currentUserId,
      receiverId: widget.otherUserId,
      text: text,
    );

    if (ok) {
      _controller.clear();
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  String _formatLastSeen(int? ts) {
    if (ts == null) return "Offline";

    final date = DateTime.fromMillisecondsSinceEpoch(ts);
    final diff = DateTime.now().difference(date);

    if (diff.inMinutes < 1) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes} min ago";
    if (diff.inHours < 24) return "${diff.inHours} hrs ago";
    return "${diff.inDays} days ago";
  }

  void _markVisibleMessagesAsRead(List<MessageModel> messages) {
    if (_isMarkingRead) return;

    final hasUnreadForMe = messages.any(
      (m) => m.receiverId == widget.currentUserId && !m.isSeen,
    );

    if (!hasUnreadForMe) return;

    _isMarkingRead = true;
    _provider
        .markAsRead(inquiryId: widget.inquiryId, isSeller: widget.isSeller)
        .whenComplete(() {
          _isMarkingRead = false;
        });
  }

  // ⭐ Rating Modal (UI only for now)
  void _openRatingModal() {
    int selectedRating = 0;

    final BuildContext rootContext = context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Rate Seller",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "How was your experience with this seller?",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starIndex = index + 1;
                      return IconButton(
                        iconSize: 32,
                        icon: Icon(
                          Icons.star,
                          color: selectedRating >= starIndex
                              ? Colors.amber
                              : Colors.grey.shade400,
                        ),
                        onPressed: () {
                          setModalState(() {
                            selectedRating = starIndex;
                          });
                        },
                      );
                    }),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedRating == 0
                          ? null
                          : () async {
                              try {
                                await _ratingService.submitRating(
                                  inquiryId: widget.inquiryId,
                                  sellerId: widget.otherUserId, // ALWAYS seller
                                  userId: widget.currentUserId, // ALWAYS buyer
                                  rating: selectedRating,
                                );

                                if (!mounted) {
                                  return;
                                }

                                Navigator.of(rootContext).pop();

                                ScaffoldMessenger.of(rootContext).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Rating submitted successfully",
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) {
                                  return;
                                }

                                ScaffoldMessenger.of(rootContext).showSnackBar(
                                  SnackBar(
                                    content: Text(e.toString()),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                      child: const Text("Submit Rating"),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('inquiries')
          .doc(widget.inquiryId)
          .snapshots(),
      builder: (context, inquirySnap) {
        final inquiryData = inquirySnap.data?.data() as Map<String, dynamic>?;

        final status = inquiryData?['status'] ?? 'open';
        final isCompleted = status == 'completed';

        return Scaffold(
          appBar: AppBar(
            leading: const BackButton(),

            // 🔹 SELLER CONTROL ACTION
            actions: [
              if (widget.isSeller && !isCompleted)
                IconButton(
                  icon: const Icon(Icons.check_circle_outline),
                  tooltip: 'Mark Inquiry as Completed',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Complete Inquiry'),
                        content: const Text(
                          'Are you sure you want to mark this inquiry as completed?\n\nThis will unlock rating for the buyer.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await _inquiryService.markInquiryCompleted(
                        inquiryId: widget.inquiryId,
                      );
                    }
                  },
                ),
            ],

            title: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection(widget.isSeller ? "users" : "sellers")
                  .doc(widget.otherUserId)
                  .snapshots(),
              builder: (context, userSnap) {
                if (!userSnap.hasData) {
                  return const Text("...");
                }

                final userData = userSnap.data!.data() as Map<String, dynamic>?;

                final username = userData?["username"] ?? "User";
                final profileImage = userData?["profileImage"];

                return StreamBuilder<DatabaseEvent>(
                  stream: _presenceRef.onValue,
                  builder: (context, presenceSnap) {
                    final presence = presenceSnap.data?.snapshot.value as Map?;

                    final isOnline = presence?["online"] ?? false;
                    final lastSeen = presence?["lastSeen"];

                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: profileImage != null
                              ? NetworkImage(profileImage)
                              : null,
                          child: profileImage == null
                              ? Text(
                                  username[0].toUpperCase(),
                                  style: const TextStyle(fontSize: 14),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              StreamBuilder<bool>(
                                stream: _provider.typingStream(
                                  widget.inquiryId,
                                  widget.isSeller,
                                ),
                                builder: (context, typingSnap) {
                                  final isTyping = typingSnap.data ?? false;

                                  return Text(
                                    isCompleted
                                        ? "Inquiry completed"
                                        : isTyping
                                        ? "Typing..."
                                        : isOnline
                                        ? "Online"
                                        : "Last seen ${_formatLastSeen(lastSeen)}",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isCompleted
                                          ? Colors.blueGrey
                                          : isTyping || isOnline
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<MessageModel>>(
                  stream: _provider.messagesStream(widget.inquiryId),
                  builder: (context, snapshot) {
                    final messages = snapshot.data ?? [];
                    _markVisibleMessagesAsRead(messages);

                    if (messages.isEmpty) {
                      return const Center(
                        child: Text("Start the conversation"),
                      );
                    }

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _scrollToBottom();
                    });

                    return ListView.builder(
                      controller: _scrollController,
                      itemCount: messages.length,
                      padding: const EdgeInsets.all(8),
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        return MessageBubble(
                          message: msg.text,
                          isMe: msg.senderId == widget.currentUserId,
                          timestamp: msg.timestamp,
                          isSeen: msg.isSeen,
                        );
                      },
                    );
                  },
                ),
              ),

              // ⭐ USER RATING BUTTON
              if (!widget.isSeller && isCompleted)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.star_rate),
                      label: const Text("Rate Seller"),
                      onPressed: _openRatingModal,
                    ),
                  ),
                ),

              MessageInput(
                controller: _controller,
                onSend: _send,
                isLoading: _provider.isLoading,
                inquiryId: widget.inquiryId,
                isSeller: widget.isSeller,
              ),
            ],
          ),
        );
      },
    );
  }
}
