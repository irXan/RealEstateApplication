import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RecentActivityScreen extends StatefulWidget {
  const RecentActivityScreen({super.key});

  @override
  State<RecentActivityScreen> createState() => _RecentActivityScreenState();
}

class _RecentActivityScreenState extends State<RecentActivityScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _activities = [];
  StreamSubscription<QuerySnapshot>? _sub;

  @override
  void initState() {
    super.initState();

    /// SAFE STREAM LISTENER (No rebuild storm)
    _sub = _firestore
        .collection('recent_activity')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snap) {
          final docs = snap.docs;

          /// We keep ONLY 20 latest items in UI
          final limited = docs.length > 20 ? docs.take(20).toList() : docs;

          setState(() {
            _activities = limited;
          });
        });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  String formatTimestamp(Timestamp? ts) {
    if (ts == null) return "Unknown time";
    final dt = ts.toDate();
    return DateFormat('dd MMM, hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Recent Activity")),
      body: _activities.isEmpty
          ? const Center(child: Text("No activity found"))
          : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: _activities.length,
              itemBuilder: (context, index) {
                final data = _activities[index].data();

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.notifications),
                    title: Text(
                      data['title'] ?? 'Activity',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['message'] ?? ''),
                        const SizedBox(height: 4),
                        Text(
                          formatTimestamp(data['timestamp']),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
