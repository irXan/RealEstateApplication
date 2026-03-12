import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _favRef() {
    if (_uid == null) throw Exception('User not logged in');
    return _firestore.collection('users').doc(_uid).collection('favorites');
  }

  Future<void> addToFavorites(String propertyId) async {
    await _favRef().doc(propertyId).set({
      'propertyId': propertyId,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFromFavorites(String propertyId) async {
    await _favRef().doc(propertyId).delete();
  }

  Stream<bool> isFavorite(String propertyId) {
    return _favRef().doc(propertyId).snapshots().map((doc) => doc.exists);
  }

  Stream<List<String>> getFavoriteIds() {
    return _favRef()
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((d) => d['propertyId'] as String).toList(),
        );
  }
}
