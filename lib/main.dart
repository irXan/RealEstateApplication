import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'package:realestate_app/screens/common/about_us.dart';
import 'package:realestate_app/screens/auth/role_selection_screen.dart';
import 'package:realestate_app/screens/common/setting_screen.dart';
import 'package:realestate_app/services/push_notification_service.dart';
import 'package:realestate_app/starter/session_checker.dart';
import 'package:realestate_app/screens/user/property_list_screen.dart';
import 'package:realestate_app/screens/common/chat_list_screen.dart';
import 'package:realestate_app/screens/common/chat_screen.dart';
import 'package:realestate_app/screens/common/edit_profile_screen.dart';
import 'package:realestate_app/screens/common/profile_screen.dart';
import 'package:realestate_app/screens/user/fav_screen.dart';
import 'package:realestate_app/screens/user/top_sellers_section.dart';
import 'package:realestate_app/screens/user/contactus_screen.dart';
import 'package:realestate_app/screens/user/faq_screen.dart';
import 'package:realestate_app/services/notification_navigation.dart';
import 'firebase_options.dart';

// Services
import 'package:realestate_app/services/property_service.dart';

// 🔥 ADD THIS
import 'package:realestate_app/providers/chat_provider.dart';

// Models
import 'models/property_model.dart';

// Starter
import 'starter/splash_screen.dart';
import 'starter/onboarding_screen.dart';

// Auth
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';

// User Screens
import 'screens/user/home_screen.dart';
import 'screens/user/property_details_screen.dart';
import 'screens/user/booking_screen.dart';

// Seller Screens
import 'screens/seller/seller_dashboard_screen.dart';
import 'screens/seller/add_property_screen.dart';
import 'screens/seller/manage_properties_screen.dart';

// Admin Screens
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/manage_users_screen.dart';
import 'screens/admin/analytics_screen.dart';
import 'screens/admin/recent_activity.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    await PushNotificationService.init(userId: user.uid, role: "user");
  }

  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  OneSignal.initialize("c6f4f6ec-04b1-43ca-ab3f-0f6de5abe54c");

  OneSignal.Notifications.addForegroundWillDisplayListener((event) {
    event.notification.display();
  });

  if (!kIsWeb) {
    await GoogleSignIn.instance.initialize();
  }

  runApp(const RealEstateApp());
}

class RealEstateApp extends StatelessWidget {
  const RealEstateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PropertyService>(create: (_) => PropertyService()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: MaterialApp(
        navigatorKey: NotificationNavigation.navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'Real Estate App',
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            // ────────────────────────────────────────────────
            // Starter Routes
            // ────────────────────────────────────────────────
            case '/':
              return MaterialPageRoute(builder: (_) => const SessionChecker());

            case '/splash':
              return MaterialPageRoute(builder: (_) => const SplashScreen());

            case '/onboarding':
              return MaterialPageRoute(builder: (_) => OnboardingScreen());

            case '/about-us':
              return MaterialPageRoute(builder: (_) => const AboutUsScreen());

            // ────────────────────────────────────────────────
            // Auth Routes
            // ────────────────────────────────────────────────
            case '/login':
              return MaterialPageRoute(builder: (_) => const LoginScreen());

            case '/signup':
              return MaterialPageRoute(builder: (_) => const SignupScreen());

            case '/role-selection':
              return MaterialPageRoute(
                builder: (_) => const RoleSelectionScreen(),
              );

            // ────────────────────────────────────────────────
            // Common Routes
            // ────────────────────────────────────────────────
            case '/chat':
              final args = settings.arguments as Map<String, dynamic>?;
              return MaterialPageRoute(
                builder: (_) => ChatScreen(
                  inquiryId: args?['inquiryId'] ?? '',
                  currentUserId: args?['currentUserId'] ?? '',
                  otherUserId: args?['otherUserId'] ?? '',
                  isSeller: args?['isSeller'] ?? false,
                ),
              );

            case '/chats':
              return MaterialPageRoute(
                builder: (_) => const ChatListScreen(isSeller: false),
              );

            case '/seller/chats':
              return MaterialPageRoute(
                builder: (_) => const ChatListScreen(isSeller: true),
              );

            case '/edit-profile':
              final args = settings.arguments as Map<String, dynamic>?;
              return MaterialPageRoute(
                builder: (_) =>
                    EditProfileScreen(role: args?['role'] ?? 'user'),
              );

            case '/profile':
              return MaterialPageRoute(builder: (_) => const ProfileScreen());

            case '/settings':
              return MaterialPageRoute(builder: (_) => const SettingsScreen());

            // ────────────────────────────────────────────────
            // User Routes
            // ────────────────────────────────────────────────
            case '/home':
              return MaterialPageRoute(builder: (_) => const HomeScreen());

            case '/favorites':
              return MaterialPageRoute(builder: (_) => FavoritesScreen());

            case '/property-list':
              return MaterialPageRoute(builder: (_) => PropertyListScreen());

            case '/property-details':
              final args = settings.arguments as Map?;
              return MaterialPageRoute(
                builder: (_) =>
                    PropertyDetailsPage(property: args?["property"]),
              );

            case '/booking':
              final args = settings.arguments;
              if (args != null && args is Property) {
                return MaterialPageRoute(
                  builder: (_) => BookingScreen(
                    propertyId: args.id,
                    sellerId: args.sellerId,
                    propertyTitle: args.title,
                    propertyImage: args.imageUrls.isNotEmpty
                        ? args.imageUrls.first
                        : null,
                    price: args.price,
                    propertyStatus: args.status,
                  ),
                );
              }
              return MaterialPageRoute(builder: (_) => const BookingScreen());

            case '/contactus':
              return MaterialPageRoute(builder: (_) => const Contactus());

            case '/faq':
              return MaterialPageRoute(builder: (_) => const FaqPage());

            case '/top-sellers':
              return MaterialPageRoute(
                builder: (_) => const TopSellersSection(),
              );

            // ────────────────────────────────────────────────
            // Seller Routes
            // ────────────────────────────────────────────────
            case '/seller-dashboard':
              final args = settings.arguments as Map<String, dynamic>? ?? {};
              return MaterialPageRoute(
                builder: (_) =>
                    SellerDashboardScreen(sellerId: args["sellerId"] ?? ""),
              );

            case '/add-property':
              final args = settings.arguments as Map?;
              return MaterialPageRoute(
                builder: (_) =>
                    AddPropertyPage(sellerId: args?['sellerId'] ?? ''),
              );

            case '/manage-properties':
              return MaterialPageRoute(
                builder: (_) => const ManagePropertiesScreen(),
              );

            // ────────────────────────────────────────────────
            // Admin Routes
            // ────────────────────────────────────────────────
            case '/admin-dashboard':
              return MaterialPageRoute(
                builder: (_) => const AdminDashboardScreen(),
              );

            case '/manage-users':
              return MaterialPageRoute(
                builder: (_) => const ManageUsersScreen(),
              );

            case '/analytics':
              return MaterialPageRoute(builder: (_) => const AnalyticsScreen());

            case '/recent-activity':
              return MaterialPageRoute(
                builder: (_) => const RecentActivityScreen(),
              );

            default:
              return null;
          }
        },
      ),
    );
  }
}
