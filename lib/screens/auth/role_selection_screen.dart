import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:realestate_app/services/push_notification_service.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _loading = false;

  Future<void> _selectRole(String role) async {
    setState(() => _loading = true);

    final user = FirebaseAuth.instance.currentUser!;
    final uid = user.uid;
    final email = user.email ?? "";
    final username = user.displayName ?? "";

    final data = {
      "uid": uid,
      "username": username,
      "email": email,
      "role": role,
      "isSeller": role == "seller",
      "isBlocked": false,
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    };

    if (role == "seller") {
      await FirebaseFirestore.instance.collection("sellers").doc(uid).set(data);
      Navigator.pushReplacementNamed(
        context,
        "/seller-dashboard",
        arguments: {"sellerId": uid},
      );
    } else {
      await FirebaseFirestore.instance.collection("users").doc(uid).set(data);
      Navigator.pushReplacementNamed(context, "/home");
    }

    await PushNotificationService.init(role: role, userId: uid);

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, "/session-checker");
  }

  Widget _roleCard({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(icon, size: 30),
            const SizedBox(width: 14),
            Text(title, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Choose Role")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _roleCard(
              title: "Continue as User",
              icon: Icons.person,
              onTap: () => _selectRole("user"),
            ),
            _roleCard(
              title: "Continue as Seller",
              icon: Icons.store,
              onTap: () => _selectRole("seller"),
            ),
          ],
        ),
      ),
    );
  }
}
