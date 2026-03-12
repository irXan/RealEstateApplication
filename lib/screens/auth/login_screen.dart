import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:realestate_app/services/auth_service.dart';
import 'package:realestate_app/services/presence_service.dart';
import 'package:realestate_app/services/push_notification_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final PresenceService _presenceService = PresenceService();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  final bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ----------------------------------------------------
  // LOGIN
  // ----------------------------------------------------
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    FocusScope.of(context).unfocus();

    try {
      final auth = AuthService();

      final result = await auth.login(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final role = result["role"] as String;
      final uid = FirebaseAuth.instance.currentUser!.uid;

      _presenceService.start();

      if (!mounted) return;

      if (role == "admin") {
        Navigator.pushReplacementNamed(context, "/admin-dashboard");
      } else if (role == "seller") {
        Navigator.pushReplacementNamed(
          context,
          "/seller-dashboard",
          arguments: {"sellerId": uid},
        );
      } else {
        Navigator.pushReplacementNamed(context, "/home");
      }
    } on FirebaseAuthException catch (e) {
      String message = "Login failed";

      if (e.code == "user-not-found" || e.code == "wrong-password") {
        message = "Invalid email or password";
      } else if (e.code == "user-disabled") {
        message = "This account has been disabled";
      } else if (e.code == "too-many-requests") {
        message = "Too many attempts. Try again later.";
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Login failed")));
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // ----------------------------------------------------
  // GOOGLE LOGIN
  // ----------------------------------------------------
  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      final auth = AuthService();

      final userCredential = await auth.signInWithGoogle();

      final uid = userCredential.user!.uid;

      final sellerDoc = await FirebaseFirestore.instance
          .collection("sellers")
          .doc(uid)
          .get();

      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

      _presenceService.start();

      if (!mounted) return;

      if (!sellerDoc.exists && !userDoc.exists) {
        Navigator.pushReplacementNamed(context, "/role-selection");
      } else if (sellerDoc.exists) {
        await PushNotificationService.init(role: "seller", userId: uid);

        Navigator.pushReplacementNamed(
          context,
          "/seller-dashboard",
          arguments: {"sellerId": uid},
        );
      } else {
        await PushNotificationService.init(role: "user", userId: uid);

        Navigator.pushReplacementNamed(context, "/home");
      }
    } catch (e) {
      debugPrint("🔥 GOOGLE LOGIN ERROR: $e");

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // ----------------------------------------------------
  // UI
  // ----------------------------------------------------
  @override
  Widget build(BuildContext context) {
    const Color blueAccent = Color(0xFF1E88E5);
    const Color softWhite = Color(0xFFF9FBFF);

    return Scaffold(
      backgroundColor: blueAccent,

      persistentFooterButtons: [
        Center(
          child: TextButton(
            onPressed: () {
              // TODO: Navigate to Terms & Services page
            },
            child: const Text(
              "Terms & Services",
              style: TextStyle(color: Colors.black87),
            ),
          ),
        ),
      ],

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 35),
            decoration: BoxDecoration(
              color: softWhite,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.1),
                  blurRadius: 15,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.asset('assets/animations/up.json', height: 150),
                  const SizedBox(height: 10),
                  Text(
                    "Welcome Back",
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      color: blueAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 25),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: "Email"),
                    validator: (v) =>
                        v == null || v.isEmpty ? "Enter email" : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: const InputDecoration(labelText: "Password"),
                    validator: (v) =>
                        v == null || v.length < 6 ? "Invalid password" : null,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : const Text("LOGIN"),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    children: const [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text("OR"),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      icon: Image.asset("assets/icons/google.png", height: 20),
                      label: const Text("Continue with Google"),
                      onPressed: _isLoading ? null : _loginWithGoogle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
