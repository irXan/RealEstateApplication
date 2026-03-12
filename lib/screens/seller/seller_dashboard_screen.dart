import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'seller_bottom_navbar.dart';
import 'package:realestate_app/services/notification_navigation.dart';

class SellerDashboardScreen extends StatefulWidget {
  final String sellerId;
  const SellerDashboardScreen({super.key, required this.sellerId});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  String get _sellerId => widget.sellerId;

  // Use 'sellers' collection for seller profile (matches your DB screenshot)
  Stream<DocumentSnapshot<Map<String, dynamic>>> _sellerStream() {
    return FirebaseFirestore.instance
        .collection('sellers')
        .doc(_sellerId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _propertiesStream() {
    return FirebaseFirestore.instance
        .collection('properties')
        .where('sellerId', isEqualTo: _sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void initState() {
    super.initState();
    _handleInitialMessage();
  }

  Future<void> _handleInitialMessage() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();

    if (message != null) {
      final inquiryId = message.data['inquiryId'];
      final isSeller = message.data['sellerId'] != null;

      if (inquiryId != null) {
        NotificationNavigation.openChat(
          inquiryId: inquiryId,
          isSeller: isSeller,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text(
          "Seller Dashboard",
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _sellerStream(),
        builder: (context, sellerSnap) {
          // show loader while fetching seller doc
          if (sellerSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // if seller doc missing, try telling the user
          if (!sellerSnap.hasData || !sellerSnap.data!.exists) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Seller profile not found for this account.',
                  style: GoogleFonts.poppins(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final sellerData = sellerSnap.data!.data() ?? <String, dynamic>{};
          final profileImage = sellerData['profileImage'];
          final sellerName =
              (sellerData['username'] as String?)?.trim().isNotEmpty == true
              ? sellerData['username'] as String
              : (sellerData['email'] as String?) ?? "Seller";

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _propertiesStream(),
            builder: (context, propertySnap) {
              if (propertySnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (propertySnap.hasError) {
                return Center(
                  child: Text(
                    'Failed to load properties: ${propertySnap.error}',
                    style: GoogleFonts.poppins(color: Colors.red),
                  ),
                );
              }

              final docs = propertySnap.data?.docs ?? [];

              final totalListings = docs.length;
              final activeListings = docs
                  .where(
                    (d) => (d.data()['status'] ?? 'For Sale') == 'For Sale',
                  )
                  .length;
              final soldListings = docs
                  .where(
                    (d) => (d.data()['status'] ?? '').toString().toLowerCase().contains('sold'),
                  )
                  .length;

              final recentActivities = docs.take(5).map((d) {
                final data = d.data();
                final title = (data['title'] as String?) ?? 'Untitled Property';
                final status = (data['status'] as String?) ?? 'For Sale';
                final time = _formatDate(
                  (data['createdAt'] as Timestamp?)?.toDate(),
                );

                return status == "Sold"
                    ? "✅ You marked '$title' as Sold ($time)"
                    : "🏠 You listed '$title' ($time)";
              }).toList();

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSellerWelcomeCard(
                      sellerName,
                      profileImage: profileImage,
                    ),
                    const SizedBox(height: 20),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.25,
                      children: [
                        _DashboardCard(
                          title: "Total Listings",
                          count: totalListings,
                          icon: Icons.home_work_outlined,
                          color: const Color(0xFF02AA99),
                        ),
                        _DashboardCard(
                          title: "Active",
                          count: activeListings,
                          icon: Icons.list_alt_outlined,
                          color: const Color(0xFFFFA000),
                        ),
                        _DashboardCard(
                          title: "Sold",
                          count: soldListings,
                          icon: Icons.check_circle_outline,
                          color: const Color(0xFF6C63FF),
                        ),
                        const _DashboardCard(
                          title: "Inquiries",
                          count: 0,
                          icon: Icons.mail_outline,
                          color: Color(0xFFE91E63),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Text(
                      "Recent Activity",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (recentActivities.isEmpty)
                      Text(
                        "No activity yet. Start listing your first property!",
                        style: GoogleFonts.poppins(color: Colors.grey[600]),
                      )
                    else
                      Column(
                        children: recentActivities.map((msg) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              msg,
                              style: GoogleFonts.poppins(fontSize: 13),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 80),
                  ],
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: SellerBottomNavBar(
        selectedIndex: 0,
        onItemTapped: (int index) {
          // Keep callback minimal here (navigation handled by bottom nav)
        },
        sellerId: _sellerId,
      ),
    );
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) return 'recently';
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inDays > 30) {
      final m = (diff.inDays / 30).floor();
      return '$m month${m > 1 ? 's' : ''} ago';
    } else if (diff.inDays > 0) {
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
    } else {
      return 'just now';
    }
  }

  Widget _buildSellerWelcomeCard(String name, {String? profileImage}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundImage:
                  profileImage != null && profileImage.toString().isNotEmpty
                  ? NetworkImage(profileImage)
                  : null,
              child: profileImage == null || profileImage.toString().isEmpty
                  ? const Icon(Icons.person, size: 28)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $name 👋',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Manage your listings and activity here",
                    style: GoogleFonts.poppins(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                // pass sellerId to profile route; route should read arguments['sellerId']
                Navigator.pushNamed(
                  context,
                  '/profile',
                  arguments: {"sellerId": _sellerId},
                );
              },
              icon: const Icon(Icons.person_2_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _DashboardCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            "$count",
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: GoogleFonts.poppins(color: Colors.grey[600])),
        ],
      ),
    );
  }
}
