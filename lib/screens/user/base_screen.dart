import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/app_theme.dart';

class BaseScreen extends StatefulWidget {
  final Widget body;
  final int currentIndex;
  final Color backgroundColor;
  final bool showBackButton;

  const BaseScreen({
    super.key,
    required this.body,
    this.currentIndex = 0,
    this.backgroundColor = AppTheme.backgroundColor,
    this.showBackButton = false,
  });

  @override
  State<BaseScreen> createState() => _BaseScreenState();
}

class _BaseScreenState extends State<BaseScreen> {
  late int index;
  final LinearGradient _backgroundGradient = const LinearGradient(
    colors: [
      Color(0xFFE1F5FE), // very light sky blue
      Color(0xFFB3E5FC), // soft sky blue
      Color(0xFF80DEEA), // soft teal-ish
    ],

    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    index = widget.currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: widget.showBackButton
          ? null
          : Drawer(
              backgroundColor: Colors.white,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    padding: EdgeInsets.zero,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFB3E5FC), Color(0xFFE1F5FE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),

                    child: Center(
                      child: Text(
                        'MY ESTATE',
                        style: GoogleFonts.orbitron(
                          color: Colors.black87,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),

                  _drawerItem(Icons.home_outlined, 'Home', '/home'),
                  _drawerItem(
                    Icons.favorite_border,
                    'Favourites',
                    '/favorites',
                  ),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('inquiries')
                        .where(
                          'userId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                        )
                        .where('unreadByUser', isEqualTo: true)
                        .snapshots(),

                    builder: (context, snapshot) {
                      final unreadCount = snapshot.hasData
                          ? snapshot.data!.docs.length
                          : 0;

                      return ListTile(
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.message, color: Color(0xFF0288D1)),
                            if (unreadCount > 0)
                              Positioned(
                                right: -6,
                                top: -6,
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    unreadCount.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),

                        title: Text(
                          'My Chats',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                        onTap: () =>
                            Navigator.pushReplacementNamed(context, '/chats'),
                      );
                    },
                  ),

                  _drawerItem(Icons.person_outline, 'Profile', '/profile'),
                  _drawerItem(Icons.support_agent, 'Contact Us', '/contactus'),
                  _drawerItem(Icons.search, 'About Us', '/about-us'),
                  _drawerItem(Icons.help_outline, "FAQ's", '/faq'),
                  _drawerItem(Icons.settings, "Settings", '/settings'),
                ],
              ),
            ),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFFD4AF37)),
        centerTitle: true,
        leading: widget.showBackButton
            ? null
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('inquiries')
                    .where(
                      'userId',
                      isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                    )
                    .where('unreadByUser', isEqualTo: true)
                    .snapshots(),

                builder: (context, snapshot) {
                  final unreadCount = snapshot.hasData
                      ? snapshot.data!.docs.length
                      : 0;

                  return IconButton(
                    onPressed: () => Scaffold.of(context).openDrawer(),
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.menu, size: 28),
                        if (unreadCount > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),

                              child: Text(
                                unreadCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),

        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 8),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/home');
              },

              child: Text(
                'MY ESTATE',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 22,
                  letterSpacing: 2,

                  shadows: [
                    Shadow(
                      blurRadius: 2.0,
                      color: Colors.black.withValues(alpha: 0.6),
                      offset: const Offset(1.0, 1.0),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      body: Stack(
        children: [
          // gradient background
          Container(decoration: BoxDecoration(gradient: _backgroundGradient)),
          // page body
          widget.body,
          // bottom nav bar
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomNavBar()),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, String route) {
    return ListTile(
      leading: Icon(icon, color: Color(0xFF0288D1)),

      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
      onTap: () => Navigator.pushReplacementNamed(context, route),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.transparent.withOpacity(0.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.home_outlined, 0, "Home", '/home'),
          _buildNavItem(Icons.search, 1, "Explore", '/property-list'),
          _buildNavItem(Icons.person_outline, 3, "Profile", '/profile'),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    int pageIndex,
    String label,
    String route,
  ) {
    final bool isSelected = index == pageIndex;
    return GestureDetector(
      onTap: () {
        setState(() {
          index = pageIndex;
        });

        Navigator.pushReplacementNamed(context, route);
      },

      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? AppTheme.accentOrange : Colors.white,
            size: 26,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppTheme.accentOrange : Colors.white,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
