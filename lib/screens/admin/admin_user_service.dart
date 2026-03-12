import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminUserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ---------------------------------------------------------------------------
  // STREAMS (REALTIME USERS + SELLERS)
  // ---------------------------------------------------------------------------
  Stream<List<Map<String, dynamic>>> fetchAllUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snap) => snap.docs.map(_docToAccountMap('users')).toList());
  }

  Stream<List<Map<String, dynamic>>> fetchAllSellers() {
    return _firestore
        .collection('sellers')
        .snapshots()
        .map((snap) => snap.docs.map(_docToAccountMap('sellers')).toList());
  }

  // Normalize document to unified account map
  Map<String, dynamic> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  _docToAccountMap(String collection) {
    return (doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};

      final username =
          data['username'] ??
          data['name'] ??
          data['fullName'] ??
          data['displayName'] ??
          data['email'] ??
          'No Name';

      final role =
          data['role'] ?? (collection == 'sellers' ? 'seller' : 'user');

      final isBlocked = data['isBlocked'] as bool? ?? false;

      return {
        'id': doc.id,
        'collection': collection,
        'username': username,
        'email': data['email'] ?? '',
        'role': role,
        'isBlocked': isBlocked,
        ...data, // keep all real fields
      };
    };
  }

  // ---------------------------------------------------------------------------
  // FETCH (NON-STREAM)
  // ---------------------------------------------------------------------------
  Future<List<Map<String, dynamic>>> fetchAllAccounts() async {
    final usersSnap = await _firestore.collection('users').get();
    final sellersSnap = await _firestore.collection('sellers').get();

    final List<Map<String, dynamic>> list = [];

    for (var d in usersSnap.docs) {
      final data = d.data();
      list.add({
        'id': d.id,
        'collection': 'users',
        'username':
            data['username'] ?? data['name'] ?? data['email'] ?? 'No Name',
        'email': data['email'] ?? '',
        'role': data['role'] ?? 'user',
        ...data,
      });
    }

    for (var d in sellersSnap.docs) {
      final data = d.data();
      list.add({
        'id': d.id,
        'collection': 'sellers',
        'username':
            data['username'] ?? data['name'] ?? data['email'] ?? 'No Name',
        'email': data['email'] ?? '',
        'role': data['role'] ?? 'seller',
        ...data,
      });
    }

    return list;
  }

  // ---------------------------------------------------------------------------
  // BLOCK / UNBLOCK
  // ---------------------------------------------------------------------------
  Future<void> banUser(String uid, {required bool isBlocked}) async {
    final userRef = _firestore.collection('users').doc(uid);
    final sellerRef = _firestore.collection('sellers').doc(uid);

    final userDoc = await userRef.get();
    final sellerDoc = await sellerRef.get();

    if (userDoc.exists) {
      await userRef.set({
        'isBlocked': isBlocked,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    if (sellerDoc.exists) {
      await sellerRef.set({
        'isBlocked': isBlocked,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // Activity Log
    await logActivity(
      type: 'block_toggle',
      title: isBlocked ? 'Account Blocked' : 'Account Unblocked',
      message: 'Account $uid has been ${isBlocked ? 'blocked' : 'unblocked'}.',
      targetId: uid,
    );
  }

  // ---------------------------------------------------------------------------
  // UPDATE USER / SELLER DETAILS
  // ---------------------------------------------------------------------------
  Future<void> updateAccountDetails(
    String id, {
    required String collection,
    String? username,
    String? email,
    bool? isBlocked,
    Map<String, dynamic>? extra,
  }) async {
    final data = <String, dynamic>{
      'username': ?username,
      'email': ?email,
      'isBlocked': ?isBlocked,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (extra != null) data.addAll(extra);

    await _firestore
        .collection(collection)
        .doc(id)
        .set(data, SetOptions(merge: true));

    // Log
    await logActivity(
      type: 'update_account',
      title: 'Account Updated',
      message: 'Admin updated account $id.',
      targetId: id,
    );
  }

  // ---------------------------------------------------------------------------
  // DELETE USER / SELLER
  // ---------------------------------------------------------------------------
  Future<void> deleteUser(String uid) async {
    final batch = _firestore.batch();

    batch.delete(_firestore.collection('users').doc(uid));
    batch.delete(_firestore.collection('sellers').doc(uid));

    await batch.commit();

    await logActivity(
      type: 'delete_account',
      title: 'User Deleted',
      message: 'User $uid was deleted.',
      targetId: uid,
    );
  }

  Future<void> deleteSeller(String sellerId) async {
    final batch = _firestore.batch();

    batch.delete(_firestore.collection('sellers').doc(sellerId));

    final props = await _firestore
        .collection('properties')
        .where('sellerId', isEqualTo: sellerId)
        .get();

    for (var p in props.docs) {
      batch.delete(p.reference);
    }

    await batch.commit();

    await logActivity(
      type: 'delete_seller',
      title: 'Seller & Properties Deleted',
      message:
          'Seller $sellerId and all their properties were deleted by admin.',
      targetId: sellerId,
    );
  }

  Future<void> deleteAccount({
    required String id,
    required String collection,
    bool deletePropertiesIfSeller = false,
  }) async {
    if (collection == 'sellers') {
      if (deletePropertiesIfSeller) {
        await deleteSeller(id);
      } else {
        await _firestore.collection('sellers').doc(id).delete();
      }
    } else {
      await deleteUser(id);
    }
  }

  // ---------------------------------------------------------------------------
  // DASHBOARD STATS
  // ---------------------------------------------------------------------------
  Future<Map<String, int>> getUserCounts() async {
    final u = await _firestore.collection('users').get();
    final s = await _firestore.collection('sellers').get();
    final p = await _firestore.collection('properties').get();

    return {
      'totalUsers': u.size,
      'totalSellers': s.size,
      'totalProperties': p.size,
    };
  }

  // ---------------------------------------------------------------------------
  // ADMIN NAME
  // ---------------------------------------------------------------------------
  Future<String> getAdminName(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return 'Admin';

      final data = doc.data()!;
      final name = data['username'] ?? data['name'] ?? data['email'];

      return (name != null && name.toString().trim().isNotEmpty)
          ? name
          : 'Admin';
    } catch (_) {
      return 'Admin';
    }
  }

  // ---------------------------------------------------------------------------
  // CHECK IF ADMIN EXISTS
  // ---------------------------------------------------------------------------
  Future<bool> adminExists() async {
    final snap = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  // ---------------------------------------------------------------------------
  // LOG ACTIVITY
  // ---------------------------------------------------------------------------
  Future<void> logActivity({
    required String type,
    required String title,
    required String message,
    String? targetId,
  }) async {
    final adminUid = _auth.currentUser?.uid ?? 'unknown';

    await _firestore.collection('recent_activity').add({
      'type': type,
      'title': title,
      'message': message,
      'by': adminUid,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,

      'targetId': targetId,
    });

    // STEP 2: CLEANUP — keep only latest 20 notifications
    const int maxNotifications = 20;

    final query = await _firestore
        .collection('recent_activity')
        .orderBy('timestamp', descending: true)
        .get();

    if (query.docs.length > maxNotifications) {
      // All docs AFTER index 20 should be deleted
      final oldDocs = query.docs.skip(maxNotifications);

      for (var doc in oldDocs) {
        await doc.reference.delete();
      }
    }
  }
}
