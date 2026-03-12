// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:lottie/lottie.dart';
// import '../../Controllers/auth_controller.dart';
// import '../../services/auth_service.dart';
//
// class ForgotPasswordScreen extends StatefulWidget {
//   const ForgotPasswordScreen({super.key});
//
//   @override
//   State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
// }
//
// class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final TextEditingController _emailController = TextEditingController();
//   final AuthService _authService = AuthService();
//   bool _isLoading = false;
//
//   Future<void> _resetPassword() async {
//     if (_formKey.currentState!.validate()) {
//       setState(() {
//         _isLoading = true; // Show loading spinner
//       });
//       try {
//         await _authService.resetPassword(_emailController.text);
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Password reset link sent! Check your email.")),
//         );
//         Navigator.pushNamed(context, '/loginScreen'); // Return to login after success
//       } on FirebaseAuthException catch (e) {
//         String message = 'Error: ${e.message ?? e.code}';
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(message)),
//         );
//       } finally {
//         setState(() {
//           _isLoading = false; // Stop loading spinner
//         });
//       }
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 1,
//         title: Text(
//           "FORGOT PASSWORD",
//           style: GoogleFonts.orbitron(
//             color: const Color(0xFFD4AF37),
//             fontWeight: FontWeight.bold,
//             fontSize: 26,
//           ),
//         ),
//         centerTitle: true,
//         iconTheme: const IconThemeData(color: Color(0xFFD4AF37)),
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(20),
//           child: Form(
//             key: _formKey,
//             child: Column(
//               children: [
//                 Lottie.asset(
//                   'assets/animations/up.json', // Use the same animation as other screens
//                   height: 180,
//                   width: 180,
//                 ),
//                 Text(
//                   "Reset Your Password",
//                   style: GoogleFonts.poppins(
//                     fontSize: 24,
//                     color: const Color(0xFFD4AF37),
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//                 const SizedBox(height: 10),
//                 Text(
//                   "Enter your email to receive a reset link",
//                   style: GoogleFonts.montserrat(
//                     fontSize: 14,
//                     color: Colors.black54,
//                     letterSpacing: 1.1,
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 _buildTextField(
//                   controller: _emailController,
//                   hintText: "Email",
//                   validatorText: "Please enter your email",
//                   validator: (value) {
//                     if (value == null || value.isEmpty) {
//                       return "Please enter your email";
//                     }
//                     if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
//                         .hasMatch(value)) {
//                       return "Please enter a valid email";
//                     }
//                     return null;
//                   },
//                 ),
//                 const SizedBox(height: 30),
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     onPressed: _isLoading ? null : _resetPassword,
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFFD4AF37),
//                       padding: const EdgeInsets.symmetric(vertical: 14),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                       elevation: 5,
//                     ),
//                     child: _isLoading
//                         ? const CircularProgressIndicator(color: Colors.white)
//                         : Text(
//                       "Send Reset Link",
//                       style: GoogleFonts.poppins(
//                         color: Colors.white,
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text(
//                       "Remember your password? ",
//                       style: GoogleFonts.montserrat(
//                         color: Colors.black54,
//                         fontSize: 13,
//                       ),
//                     ),
//                     GestureDetector(
//                       onTap: () {
//                         Navigator.pushNamed(context, '/loginScreen');
//                       },
//                       child: Text(
//                         "Login",
//                         style: GoogleFonts.poppins(
//                           color: const Color(0xFFD4AF37),
//                           fontSize: 13,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String hintText,
//     required String validatorText,
//     String? Function(String?)? validator,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       child: TextFormField(
//         controller: controller,
//         validator: validator ??
//                 (value) {
//               if (value == null || value.isEmpty) {
//                 return validatorText;
//               }
//               return null;
//             },
//         decoration: InputDecoration(
//           hintText: hintText,
//           hintStyle: GoogleFonts.poppins(color: Colors.black38),
//           filled: true,
//           fillColor: Colors.white,
//           contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 2),
//           ),
//           errorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Colors.red),
//           ),
//           focusedErrorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Colors.red),
//           ),
//         ),
//         style: GoogleFonts.poppins(color: Colors.black87),
//       ),
//     );
//   }
// }