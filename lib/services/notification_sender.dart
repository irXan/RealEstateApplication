import 'dart:convert';
import 'package:http/http.dart' as http;

class NotificationSender {
  static const String restApiKey =
      "os_v2_app_y32pn3aewfb4vkz7b5w6lk7fjq663dww5hbuuqubpjxh54aeclkukq3c6f4anotjsbte3xusimd6xsrkegrx6kp3d4vr46l6ibvgv5q";
  static const String appId = "c6f4f6ec-04b1-43ca-ab3f-0f6de5abe54c";

  static Future<void> sendPush({
    required String receiverId,
    required String title,
    required String message,
  }) async {
    await http.post(
      Uri.parse("https://onesignal.com/api/v1/notifications"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Basic $restApiKey",
      },
      body: jsonEncode({
        "app_id": appId,
        "include_external_user_ids": [receiverId],
        "headings": {"en": title},
        "contents": {"en": message},
      }),
    );
  }

  static Future<void> sendChatPush({
    required String receiverId,
    required String message,
  }) {
    return sendPush(
      receiverId: receiverId,
      title: "New Message",
      message: message,
    );
  }
}
