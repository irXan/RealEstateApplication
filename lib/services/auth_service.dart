import 'dart:async';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:realestate_app/services/push_notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ----------------------------------------------------
  // SIGNUP
  // ----------------------------------------------------
  Future<User?> signUp({
    required String email,
    required String password,
    required String username,
    required String role,
  }) async {
    final creds = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = creds.user!.uid;

    await _firestore.collection('${role}s').doc(uid).set({
      "uid": uid,
      "username": username,
      "email": email,
      "role": role,
      "isSeller": role == "seller",
      "isBlocked": false,
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    });

    return creds.user;
  }

  // ----------------------------------------------------
  // LOGIN + ROLE
  // ----------------------------------------------------
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('Starting login for: $email');

      final creds = await _auth
          .signInWithEmailAndPassword(
            email: email.trim().toLowerCase(),
            password: password,
          )
          .timeout(const Duration(seconds: 30));

      final uid = creds.user?.uid;
      if (uid == null) throw Exception('No user ID returned');

      final sellerFuture = _firestore.collection("sellers").doc(uid).get();
      final userFuture = _firestore.collection("users").doc(uid).get();

      final results = await Future.wait([
        sellerFuture,
        userFuture,
      ]).timeout(const Duration(seconds: 10));

      final sellerDoc = results[0];
      final userDoc = results[1];

      late Map<String, dynamic> result;

      if (sellerDoc.exists) {
        result = {"role": "seller", "data": sellerDoc.data()};
      } else if (userDoc.exists) {
        result = {
          "role": userDoc.data()?["role"] ?? "user",
          "data": userDoc.data(),
        };
      } else {
        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user found with these credentials.',
        );
      }

      // ✅ PUSH INIT — CORRECT PLACE
      try {
        await PushNotificationService.init(userId: uid, role: result["role"]);
      } catch (e) {
        debugPrint("Push init failed (non-blocking): $e");
      }

      return result;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      throw FirebaseAuthException(
        code: 'login-failed',
        message: 'An error occurred during login.',
      );
    }
  }

  Future<UserCredential> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn.instance;

      final GoogleSignInAccount account = await googleSignIn.authenticate();

      final idToken = account.authentication.idToken;

      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'google-token-null',
          message: 'Google ID Token is null',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);

      final userCred = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );

      return userCred;
    } catch (e) {
      debugPrint("Google Error: $e");

      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'Google sign-in failed.',
      );
    }
  }

  // ----------------------------------------------------
  // LOGOUT
  // ----------------------------------------------------
  Future<void> logout({required String role, required String uid}) async {
    await PushNotificationService.logout();
    await _auth.signOut();
  }
}
