import 'package:bakan_app/core/config/env.dart';
import 'package:bakan_app/core/router/go_router_refresh_stream.dart';
import 'package:bakan_app/features/auth/screens/auth_screen.dart';
import 'package:bakan_app/features/calculator/screens/calculator_screen.dart';
import 'package:bakan_app/features/home/screens/dashboard_screen.dart';
import 'package:bakan_app/features/profile/screens/profile_screen.dart';
import 'package:bakan_app/features/transaction/screens/create_transaction_screen.dart';
import 'package:bakan_app/features/transaction/screens/join_transaction_screen.dart';
import 'package:bakan_app/features/transaction/screens/transaction_room_screen.dart';
import 'package:bakan_app/features/admin/screens/admin_dashboard_screen.dart';
import 'package:bakan_app/features/admin/screens/admin_layout.dart';
import 'package:bakan_app/features/admin/screens/admin_transactions_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: GoRouterRefreshStream(Supabase.instance.client.auth.onAuthStateChange),
  redirect: (context, state) {
    final session = Supabase.instance.client.auth.currentSession;
    final isLoggingIn = state.matchedLocation == '/login';

    if (session == null && !isLoggingIn) {
      return '/login';
    }

    if (session != null && isLoggingIn) {
      return '/';
    }

    // Admin Guard (Disabled for dynamic RBAC - RLS protects data)
    // if (state.matchedLocation.startsWith('/admin')) {
    //   final email = session?.user.email;
    //   if (email == null || !Env.adminEmails.contains(email)) {
    //     return '/';
    //   }
    // }

    return null;
  },
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/transaction/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return TransactionRoomScreen(transactionId: id);
      },
    ),
    GoRoute(
      path: '/create-transaction',
      builder: (context, state) => const CreateTransactionScreen(),
    ),
    GoRoute(
      path: '/calculator',
      builder: (context, state) => const CalculatorScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/join',
      builder: (context, state) {
        final code = state.uri.queryParameters['code'];
        return JoinTransactionScreen(initialCode: code);
      },
    ),
    // Admin Routes
    ShellRoute(
      builder: (context, state, child) {
        return AdminLayout(location: state.matchedLocation, child: child);
      },
      routes: [
         GoRoute(path: '/admin', builder: (context, state) => const AdminDashboardScreen()),
         GoRoute(path: '/admin/transactions', builder: (context, state) => const AdminTransactionsScreen()),
         GoRoute(path: '/admin/verification', builder: (context, state) => const AdminTransactionsScreen()), // Reuse for now
      ],
    ),
  ],
);
