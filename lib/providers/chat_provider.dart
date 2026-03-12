import 'package:flutter/foundation.dart';
import 'package:realestate_app/models/message_model.dart';
import 'package:realestate_app/services/inquiry_service.dart';

class ChatProvider with ChangeNotifier {
  final InquiryService _service = InquiryService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> sendMessage({
    required String inquiryId,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _service.sendMessage(
        inquiryId: inquiryId,
        senderId: senderId,
        receiverId: receiverId,
        text: text,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Stream<List<MessageModel>> messagesStream(String inquiryId) {
    return _service.messages(inquiryId);
  }

  Future<void> markAsRead({
    required String inquiryId,
    required bool isSeller,
  }) async {
    await _service.markAsRead(inquiryId: inquiryId, isSeller: isSeller);
  }

  Stream<bool> typingStream(String inquiryId, bool isSeller) {
    return _service.typingStream(inquiryId: inquiryId, isSeller: isSeller);
  }

  Future<void> setTyping(String inquiryId, bool isSeller, bool typing) async {
    await _service.setTyping(
      inquiryId: inquiryId,
      isSeller: isSeller,
      typing: typing,
    );
  }
}
