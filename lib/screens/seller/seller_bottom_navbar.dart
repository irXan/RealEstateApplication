import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SellerBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;
  final String sellerId;

  const SellerBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.sellerId,
  });

  Stream<int> _unreadInquiriesCount() {
    return FirebaseFirestore.instance
        .collection('inquiries')
        .where('sellerId', isEqualTo: sellerId)
        .where('unreadBySeller', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadInquiriesCount(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) {
            if (index == 0) {
              onItemTapped(index);
            } else if (index == 1) {
              Navigator.pushReplacementNamed(
                context,
                '/manage-properties',
                arguments: {'sellerId': sellerId},
              );
            } else if (index == 2) {
              Navigator.pushReplacementNamed(
                context,
                '/seller/chats',
                arguments: {'sellerId': sellerId},
              );
            }
          },
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_work),
              label: 'My Properties',
            ),

            // 🔥 INQUIRIES WITH BADGE
            BottomNavigationBarItem(
              label: 'Inquiries',
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.message),
                  if (unreadCount > 0)
                    Positioned(
                      right: -6,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
