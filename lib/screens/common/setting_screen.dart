import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:realestate_app/screens/common/privacy_screen.dart';
import 'package:realestate_app/screens/common/terms_screen.dart';
import 'package:realestate_app/screens/common/tutorial_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = false;
  bool _loadingToggle = false;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = OneSignal.User.pushSubscription.optedIn ?? false;
  }

  Future<void> _toggleNotifications(bool enabled) async {
    if (_loadingToggle) return;
    setState(() => _loadingToggle = true);

    try {
      if (enabled) {
        final accepted = await OneSignal.Notifications.requestPermission(true);
        if (!accepted) {
          if (!mounted) return;
          await showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text("Enable Notifications"),
              content: const Text(
                "Notifications are blocked. Please enable them from app settings.",
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await openAppSettings();
                  },
                  child: const Text("Open Settings"),
                ),
              ],
            ),
          );
          return;
        }
        OneSignal.User.pushSubscription.optIn();
      } else {
        OneSignal.User.pushSubscription.optOut();
      }
      if (mounted) {
        setState(() => _notificationsEnabled = enabled);
      }
    } finally {
      if (mounted) setState(() => _loadingToggle = false);
    }
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => _handleBack(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          /// 🔔 Notifications
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text("Notifications"),
              subtitle: const Text("Enable or manage push notifications"),
              trailing: _loadingToggle
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Switch(
                      value: _notificationsEnabled,
                      onChanged: _toggleNotifications,
                    ),
            ),
          ),

          const SizedBox(height: 12),

          /// 📜 Terms & Conditions
          Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text("Terms & Conditions"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TermsScreen()),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          /// 🔐 Privacy Policy
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text("Privacy Policy"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          /// 🎓 Tutorial
          Card(
            child: ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text("App Tutorial"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TutorialScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
