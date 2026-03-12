import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>?> signIn(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userCredential.user?.uid)
          .get();
      return {
        'user': userCredential.user,
        'isAdmin': userDoc['isAdmin'] ?? false,
      };
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> signUp(
    String email,
    String password,
    String username,
  ) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password.trim(),
          );
      await userCredential.user?.updateDisplayName(username.trim());
      await _firestore.collection('users').doc(userCredential.user?.uid).set({
        'email': email.trim(),
        'username': username.trim(),
        'createdAt': DateTime.now(),
        'isAdmin': false,
      });
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userCredential.user?.uid)
          .get();
      return {
        'user': userCredential.user,
        'isAdmin': userDoc['isAdmin'] ?? false,
      };
    } catch (e) {
      print('Sign-up error: $e');
      return null;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      print('Reset password error: $e');
      rethrow;
    }
  }

  Future<void> submitContactUs(
    String userId,
    String name,
    String email,
    String phoneNumber,
    String subject,
    String message,
  ) async {
    try {
      String contactId = _firestore.collection('contact_us').doc().id;
      await _firestore.collection('contact_us').doc(contactId).set({
        'userId': userId,
        'name': name,
        'email': email,
        'phoneNumber': phoneNumber,
        'subject': subject,
        'message': message,
        'dateSubmitted': DateTime.now(),
        'status': 'new',
      });
      print("Contact submitted with ID: $contactId");
    } catch (e) {
      print("Error submitting contact: $e");
    }
  }

  Future<void> addFavorite(String userId, String watchName) async {
    try {
      String favoriteId = _firestore.collection('favorites').doc().id;
      await _firestore.collection('favorites').doc(favoriteId).set({
        'userId': userId,
        'watchName': watchName,
        'addedDate': DateTime.now(),
      });
      print("Favorite added with ID: $favoriteId");
    } catch (e) {
      print("Error adding favorite: $e");
    }
  }

  Future<void> removeFavorite(String userId, String watchName) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection('favorites')
          .where('userId', isEqualTo: userId)
          .where('watchName', isEqualTo: watchName)
          .get();
      for (var doc in querySnapshot.docs) {
        await doc.reference.delete();
      }
      print("Favorite removed for watch: $watchName");
    } catch (e) {
      print("Error removing favorite: $e");
    }
  }

  Future<List<Map<String, dynamic>>> getFavorites(String userId) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection('favorites')
          .where('userId', isEqualTo: userId)
          .get();
      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print("Error getting favorites: $e");
      return [];
    }
  }
}
