import 'package:go_router/go_router.dart';
import '../screens/home_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/chats_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/add_property_screen.dart';
import '../screens/main_shell.dart';
import '../screens/apartment_details_screen.dart';
import '../screens/book_apartment_screen.dart';
import '../screens/my_bookings_screen.dart';
import '../screens/my_properties_screen.dart';
import '../screens/add_edit_property_screen.dart';
import '../screens/owner_requests_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/rate_booking_screen.dart';
import '../screens/gallery_viewer_screen.dart';
import '../screens/owned_apartments_screen.dart';
import '../screens/apartment_bookings_screen.dart';
import '../screens/booking_modifications_screen.dart';
import '../features/auth/ui/splash_screen.dart';
import '../features/auth/ui/login_screen.dart';
import '../features/auth/ui/register_screen.dart';
import '../features/auth/ui/pending_approval_screen.dart';
import '../features/auth/ui/rejected_screen.dart';
import '../features/auth/ui/edit_profile_screen.dart';
import '../features/auth/models/user_model.dart';
import '../models/chat_args.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    // Auth routes (outside shell)
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) {
        final phone = state.uri.queryParameters['phone'];
        return LoginScreen(prefilledPhone: phone);
      },
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/pending-approval',
      builder: (context, state) {
        final phone = state.uri.queryParameters['phone'];
        // Get password from extra if available (in-memory only, from register)
        final extra = state.extra as Map<String, String>?;
        final password = extra?['password'];
        return PendingApprovalScreen(
          prefilledPhone: phone ?? extra?['phone'],
          password: password, // In-memory only, not stored
        );
      },
    ),
    GoRoute(
      path: '/rejected',
      builder: (context, state) {
        final rejectReason = state.extra as String?;
        return RejectedScreen(rejectReason: rejectReason);
      },
    ),
    // Main app shell (only accessible after approval)
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/favorites',
          builder: (context, state) => const FavoritesScreen(),
        ),
        GoRoute(
          path: '/chats',
          builder: (context, state) => const ChatsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/add-property',
      builder: (context, state) => const AddPropertyScreen(),
    ),
    GoRoute(
      path: '/apartment/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return ApartmentDetailsScreen(apartmentId: id);
      },
    ),
    GoRoute(
      path: '/book/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BookApartmentScreen(apartmentId: id);
      },
    ),
    GoRoute(
      path: '/bookings',
      builder: (context, state) => const MyBookingsScreen(),
    ),
    GoRoute(
      path: '/my-properties',
      builder: (context, state) => const MyPropertiesScreen(),
    ),
    GoRoute(
      path: '/add-edit-property',
      builder: (context, state) => const AddEditPropertyScreen(),
    ),
    GoRoute(
      path: '/edit-property/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return AddEditPropertyScreen(apartmentId: id);
      },
    ),
    GoRoute(
      path: '/owner-requests',
      builder: (context, state) => const OwnerRequestsScreen(),
    ),
    GoRoute(
      path: '/owned-apartments',
      builder: (context, state) => const OwnedApartmentsScreen(),
    ),
    GoRoute(
      path: '/apartment-bookings/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        final extra = state.extra as Map<String, dynamic>?;
        final apartmentTitle = extra?['apartmentTitle'] as String? ?? 'Apartment Bookings';
        return ApartmentBookingsScreen(
          apartmentId: id,
          apartmentTitle: apartmentTitle,
        );
      },
    ),
    GoRoute(
      path: '/booking-modifications',
      builder: (context, state) => const BookingModificationsScreen(),
    ),
    // Chat route - supports both /chat/:userId and /chat with query params or extra
    GoRoute(
      path: '/chat',
      builder: (context, state) {
        // Try to get from extra (preferred - typed ChatArgs)
        final extra = state.extra;
        if (extra is ChatArgs) {
          return ChatScreen(
            otherUserId: extra.receiverId.toString(),
            apartmentId: extra.apartmentId?.toString(),
            apartmentTitle: extra.apartmentTitle,
          );
        }
        
        // Fallback: parse from query parameters
        final receiverId = state.uri.queryParameters['receiverId'] ?? 
                          state.uri.queryParameters['userId'];
        final apartmentId = state.uri.queryParameters['apartmentId'];
        final apartmentTitle = state.uri.queryParameters['apartmentTitle'];
        
        if (receiverId != null && receiverId.isNotEmpty) {
          return ChatScreen(
            otherUserId: receiverId,
            apartmentId: apartmentId,
            apartmentTitle: apartmentTitle != null ? Uri.decodeComponent(apartmentTitle) : null,
          );
        }
        
        // If no receiverId, show error
        return ChatScreen(
          otherUserId: null,
          apartmentId: null,
          apartmentTitle: null,
        );
      },
    ),
    // Also support /chat/:userId for backward compatibility
    GoRoute(
      path: '/chat/:userId',
      builder: (context, state) {
        final userId = state.pathParameters['userId']!;
        final apartmentId = state.uri.queryParameters['apartmentId'];
        final apartmentTitle = state.uri.queryParameters['apartmentTitle'];
        return ChatScreen(
          otherUserId: userId,
          apartmentId: apartmentId,
          apartmentTitle: apartmentTitle != null ? Uri.decodeComponent(apartmentTitle) : null,
        );
      },
    ),
    GoRoute(
      path: '/rate/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return RateBookingScreen(bookingId: id);
      },
    ),
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) {
        final user = state.extra as UserModel;
        return EditProfileScreen(user: user);
      },
    ),
    GoRoute(
      path: '/gallery',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final imageUrls = extra?['imageUrls'] as List<String>? ?? [];
        final initialIndex = extra?['initialIndex'] as int? ?? 0;
        return GalleryViewerScreen(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        );
      },
    ),
  ],
);

