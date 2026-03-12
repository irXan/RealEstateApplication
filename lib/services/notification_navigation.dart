import 'package:flutter/material.dart';

class NotificationNavigation {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static void openChat({required String inquiryId, required bool isSeller}) {
    navigatorKey.currentState?.pushNamed(
      '/chat',
      arguments: {'inquiryId': inquiryId, 'isSeller': isSeller},
    );
  }
}
