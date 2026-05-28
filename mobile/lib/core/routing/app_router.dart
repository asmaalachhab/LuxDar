import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/assistant/assistant_screen.dart';
import '../../features/assistant/leads_screen.dart';
import '../../features/analytics/analytics_dashboard_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/verify_email_screen.dart';
import '../../features/booking/booking_screen.dart';
import '../../features/dashboard/admin_dashboard.dart';
import '../../features/dashboard/agent_dashboard.dart';
import '../../features/dashboard/agent_property_form_screen.dart';
import '../../features/dashboard/client_dashboard.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/main_shell.dart';
import '../../features/map/map_screen.dart';
import '../../features/messages/chat_screen.dart';
import '../../features/messages/messages_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/credit/credit_screen.dart';
import '../../features/kyc/kyc_screen.dart';
import '../../features/legal/contracts_screen.dart';
import '../../features/payment/invoices_screen.dart';
import '../../features/payment/payment_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/property/property_detail_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/visits/visit_request_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = GoRouterRefreshNotifier(ref);
  
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.uri.path;
      final loaded = !auth.loading;

      if (!loaded) return null;

      final isAuthPage = loc.startsWith('/auth') ||
          loc == '/onboarding' ||
          loc == '/splash';

      final isPublicPage = loc == '/home' ||
          loc == '/search' ||
          loc == '/map' ||
          (loc.startsWith('/property/') &&
              !loc.endsWith('/book') &&
              !loc.endsWith('/visit'));

      if (!auth.isAuthenticated && !isAuthPage && !isPublicPage) {
        final redirectLoc = Uri.encodeComponent(state.uri.toString());
        return '/auth/login?redirect=$redirectLoc';
      }

      if (auth.isAuthenticated && isAuthPage && loc != '/splash') {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/auth/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/auth/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/auth/forgot', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/auth/verify-email', builder: (_, __) => const VerifyEmailScreen()),

      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
          GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
          GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen()),
          GoRoute(path: '/messages', builder: (_, __) => const MessagesScreen()),
          GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          GoRoute(path: '/assistant', builder: (_, __) => const AssistantScreen()),
        ],
      ),

      GoRoute(
        path: '/property/:id',
        builder: (context, state) => PropertyDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/property/:id/book',
        builder: (context, state) => BookingScreen(propertyId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/property/:id/visit',
        builder: (context, state) => VisitRequestScreen(propertyId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/dashboard', builder: (_, __) => const ClientDashboardScreen()),
      GoRoute(path: '/agent', builder: (_, __) => const AgentDashboardScreen()),
      GoRoute(
        path: '/agent/property/new',
        builder: (_, __) => const AgentPropertyFormScreen(),
      ),
      GoRoute(
        path: '/agent/property/:id/edit',
        builder: (context, state) => AgentPropertyFormScreen(
          property: state.extra is Map<String, dynamic> ? state.extra as Map<String, dynamic> : null,
        ),
      ),
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/booking/:id/pay',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final amount = double.tryParse(extra?['amount']?.toString() ?? '0') ?? 0.0;
          return PaymentScreen(bookingId: state.pathParameters['id']!, amount: amount);
        },
      ),
      GoRoute(path: '/invoices', builder: (_, __) => const InvoicesScreen()),
      GoRoute(path: '/kyc', builder: (_, __) => const KycScreen()),
      GoRoute(path: '/contracts', builder: (_, __) => const ContractsScreen()),
      GoRoute(path: '/credit', builder: (_, __) => const CreditSimulatorScreen()),
      GoRoute(path: '/crm/leads', builder: (_, __) => const LeadsScreen()),
      GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsDashboardScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Erreur : ${state.error}')),
    ),
  );
});

class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }
}
