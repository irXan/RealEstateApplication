import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();

  bool _isLoading = false;
  bool _isLoadingRoles = true;
  String _selectedRole = 'user';
  List<String> _availableRoles = ['user', 'seller']; // Default

  @override
  void initState() {
    super.initState();
    _checkAdminExists();
  }

  Future<void> _checkAdminExists() async {
    try {
      debugPrint('🔍 Checking if admin exists (server)...');
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get(const GetOptions(source: Source.server));

      debugPrint('📊 Admin found: ${snapshot.docs.isNotEmpty}');
      if (mounted) {
        setState(() {
          _isLoadingRoles = false;
          if (snapshot.docs.isEmpty) {
            _availableRoles = ['user', 'seller', 'admin'];
            debugPrint('✅ No admin found — showing Admin option.');
          } else {
            _availableRoles = ['user', 'seller'];
            debugPrint('❌ Admin exists — hiding Admin option.');
          }
          if (!_availableRoles.contains(_selectedRole)) {
            _selectedRole = _availableRoles[0];
          }
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error checking admin existence: $e');
      // Fallback: safe option (hide admin) to avoid accidental admin creation if we can't verify.
      if (mounted) {
        setState(() {
          _isLoadingRoles = false;
          _availableRoles = ['user', 'seller'];
          _selectedRole = _availableRoles[0];
        });
      }
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      final username = _usernameController.text.trim();

      if (username.isEmpty) {
        throw Exception('Please enter a username');
      }

      // 1) Create Firebase Auth user
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user == null) throw Exception('User creation failed');

      // small wait & token refresh to reduce sync problems on web
      await user.getIdToken(true);
      await Future.delayed(const Duration(milliseconds: 300));

      final uid = user.uid;
      final isAdmin = _selectedRole == 'admin';
      final isSeller = _selectedRole == 'seller';

      // 2) Re-check admin existence (race-case guard)
      final adminSnap = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get();
      if (isAdmin && adminSnap.docs.isNotEmpty) {
        // rollback: delete auth user we just created
        await user.delete();
        throw Exception('Admin role already taken. Contact the app owner.');
      }

      // 3) Prepare user data
      final userData = {
        'uid': uid,
        'email': email,
        'username': username,
        'role': _selectedRole,
        'isSeller': isSeller,
        'isBlocked': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isAdmin) {
        // Admin should go ONLY into users collection
        userData['updatedAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('users').doc(uid).set(userData);
      } else if (isSeller) {
        // Sellers go to sellers collection
        userData.remove('updatedAt');
        await _firestore.collection('sellers').doc(uid).set(userData);
      } else {
        // Normal users go to users collection
        userData['updatedAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('users').doc(uid).set(userData);
      }

      // 5) Redirect
      if (!mounted) return;
      if (isAdmin) {
        Navigator.pushReplacementNamed(context, '/admin-dashboard');
      } else if (isSeller) {
        Navigator.pushReplacementNamed(
          context,
          '/seller-dashboard',
          arguments: {'sellerId': uid},
        );
      } else {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Registration failed';
      if (e.code == 'email-already-in-use') message = 'Email already in use';
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e, st) {
      debugPrint('Signup error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Signup error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildRoleSelector() {
    if (_isLoadingRoles) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: CircularProgressIndicator(),
      );
    }

    return ToggleButtons(
      isSelected: List.generate(
        _availableRoles.length,
        (index) => _selectedRole == _availableRoles[index],
      ),
      onPressed: (index) {
        setState(() {
          _selectedRole = _availableRoles[index];
        });
      },
      borderRadius: BorderRadius.circular(8),
      children: _availableRoles
          .map(
            (role) => Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8,
              ),
              child: Text(role.capitalize()),
            ),
          )
          .toList(),
    );
  }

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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.asset('assets/animations/up.json', height: 150),
                  const SizedBox(height: 20),
                  Text(
                    'Create Account',
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: blueAccent,
                    ),
                  ),
                  const SizedBox(height: 30),
                  _buildTextField(
                    controller: _usernameController,
                    hintText: 'Username',
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _emailController,
                    hintText: 'Email',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _passwordController,
                    hintText: 'Password',
                    isPassword: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a password';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Sign up as:',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildRoleSelector(),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blueAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            )
                          : Text(
                              'Sign Up',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: GoogleFonts.poppins(color: Colors.grey[600]),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Login',
                          style: GoogleFonts.poppins(
                            color: blueAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    String? Function(String?)? validator,
    bool isPassword = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
      validator:
          validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter $hintText';
            }
            return null;
          },
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }
}

extension StringCap on String {
  String capitalize() {
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
