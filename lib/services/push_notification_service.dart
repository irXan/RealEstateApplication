import 'package:onesignal_flutter/onesignal_flutter.dart';

class PushNotificationService {
  static Future<void> init({
    required String userId,
    required String role,
  }) async {
    // VERY IMPORTANT — attach your firebase uid
    await OneSignal.login(userId);

    // Store role for targeting
    await OneSignal.User.addTags({"role": role});
  }

  static Future<void> logout() async {
    await OneSignal.logout();
  }
}
