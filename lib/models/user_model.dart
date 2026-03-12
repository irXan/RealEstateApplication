import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String username;
  final String role;
  final bool isSeller;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    required this.role,
    required this.isSeller,
    this.createdAt,
  });

  // Create from Firebase user (auth object)
  factory UserModel.fromFirebaseUser(
    User user, {
    String role = 'user',
    bool isSeller = false,
  }) {
    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      username: user.displayName ?? '',
      role: role,
      isSeller: isSeller,
      createdAt: DateTime.now(),
    );
  }

  // Create from Firestore data
  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      uid: data['uid'] ?? '',
      email: data['email'] ?? '',
      username: data['username'] ?? '',
      role: data['role'] ?? 'user',
      isSeller: data['isSeller'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // Convert to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'role': role,
      'isSeller': isSeller,
      'createdAt': createdAt,
    };
  }
}
