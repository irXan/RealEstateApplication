import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:realestate_app/config/app_theme.dart';
import 'package:realestate_app/services/presence_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:realestate_app/services/property_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final PresenceService _presenceService = PresenceService();
  final ImagePicker _picker = ImagePicker();
  bool _uploadingImage = false;

  String? _role;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _detectRole();
    _presenceService.start(); // 🔥 VERY IMPORTANT
  }

  Future<void> _detectRole() async {
    final uid = _auth.currentUser!.uid;

    final userDoc = await _firestore.collection("users").doc(uid).get();
    _role = userDoc.exists ? userDoc["role"] : "seller";

    setState(() => _loading = false);
  }

  Future<void> _pickAndUploadProfileImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 800,
    );

    if (picked == null) return;

    setState(() => _uploadingImage = true);

    try {
      dynamic imageData;

      if (kIsWeb) {
        imageData = await picked.readAsBytes();
      } else {
        imageData = picked;
      }

      final service = PropertyService();
      final imageUrl = await service.uploadSingleImage(imageData);

      final uid = _auth.currentUser!.uid;
      final collection = _role == "seller" ? "sellers" : "users";

      await _firestore.collection(collection).doc(uid).update({
        "profileImage": imageUrl,
      });
    } catch (e) {
      debugPrint("❌ Profile image upload error: $e");
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser!.uid;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final collection = _role == "seller" ? "sellers" : "users";

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Profile",
          style: GoogleFonts.orbitron(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
              return;
            }

            // fallback (deep-link / cold start case)
            if (_role == "user") {
              Navigator.pushReplacementNamed(context, '/home');
            } else if (_role == "seller") {
              Navigator.pushReplacementNamed(
                context,
                '/seller-dashboard',
                arguments: {'sellerId': uid},
              );
            } else {
              Navigator.pushReplacementNamed(context, '/admin-dashboard');
            }
          },
        ),

        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection(collection).doc(uid).snapshots(),
        builder: (context, userSnap) {
          if (!userSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = userSnap.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(child: Text("No profile data"));
          }

          return StreamBuilder<DatabaseEvent>(
            stream: FirebaseDatabase.instance.ref("presence/$uid").onValue,
            builder: (context, presenceSnap) {
              final presence = presenceSnap.data?.snapshot.value as Map?;

              final isOnline = presence?["online"] ?? false;
              final lastSeenMs = presence?["lastSeen"];

              final lastSeenText = lastSeenMs == null
                  ? ""
                  : DateTime.fromMillisecondsSinceEpoch(lastSeenMs).toString();

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickAndUploadProfileImage,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 60,
                            backgroundColor: AppTheme.secondaryTextColor,
                            backgroundImage: data["profileImage"] != null
                                ? NetworkImage(data["profileImage"])
                                : null,
                            child: data["profileImage"] == null
                                ? const Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.white,
                                  )
                                : null,
                          ),

                          if (_uploadingImage)
                            const Positioned.fill(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),

                          Positioned(
                            right: 6,
                            bottom: 6,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: isOnline
                                  ? Colors.green
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      data["username"] ?? "",
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Text(
                      data["email"] ?? "",
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),

                    const SizedBox(height: 6),

                    if (!isOnline && lastSeenText.isNotEmpty)
                      Text(
                        "Last seen: $lastSeenText",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),

                    const SizedBox(height: 24),

                    _info(Icons.badge, "Role", _role!.toUpperCase()),
                    _info(Icons.location_on, "Address", data["address"] ?? ""),
                    _info(Icons.phone, "Phone", data["phone"] ?? ""),

                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            203,
                            244,
                            54,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/edit-profile',
                            arguments: {'role': _role},
                          );
                        },
                        child: const Text("Edit Profile"),
                      ),
                    ),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: _logout,
                        child: const Text("Logout"),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _logout() async {
    await _presenceService.stop();
    await _auth.signOut();

    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, "/login", (_) => false);
    }
  }

  Widget _info(IconData icon, String title, String value) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}
