import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class PresenceService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  DatabaseReference? _presenceRef;
  DatabaseReference? _connectedRef;

  Future<void> start() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;

    _presenceRef = _db.ref('presence/$uid');
    _connectedRef = _db.ref('.info/connected');

    _connectedRef!.onValue.listen((event) {
      final isConnected = event.snapshot.value == true;

      if (isConnected) {
        _presenceRef!.onDisconnect().set({
          'online': false,
          'lastSeen': ServerValue.timestamp,
        });

        _presenceRef!.set({'online': true, 'lastSeen': ServerValue.timestamp});
      }
    });
  }

  Future<void> stop() async {
    if (_presenceRef == null) return;

    await _presenceRef!.set({
      'online': false,
      'lastSeen': ServerValue.timestamp,
    });
  }
}
