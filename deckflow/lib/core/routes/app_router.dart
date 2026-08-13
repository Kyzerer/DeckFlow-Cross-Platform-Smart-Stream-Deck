import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/splash_screen.dart';
import '../../presentation/screens/onboarding_screen.dart';
import '../../presentation/screens/connect_screen.dart';
import '../../presentation/screens/deck_screen.dart';
import '../../presentation/screens/settings_screen.dart';
import '../../presentation/screens/button_editor_screen.dart';
import '../../presentation/screens/desktop_dashboard_screen.dart';
import '../../presentation/screens/profiles_screen.dart';
import '../../presentation/screens/monitoring_screen.dart';
import '../../presentation/screens/login_screen.dart';
import '../../presentation/screens/account_settings_screen.dart';
import '../../presentation/screens/notification_settings_screen.dart';
import '../../presentation/screens/help_settings_screen.dart';
import '../../data/models/deck_button.dart';
import '../../presentation/providers/auth_provider.dart';

class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const connect = '/connect';
  static const deck = '/deck';
  static const settings = '/settings';
  static const accountSettings = '/settings/account';
  static const notificationSettings = '/settings/notifications';
  static const helpSettings = '/settings/help';
  static const buttonEditor = '/button-editor';
  static const desktopDashboard = '/desktop-dashboard';
  static const profiles = '/profiles';
  static const monitoring = '/monitoring';
}

bool get isWindowsDesktop => !kIsWeb && 
    Platform.isWindows && 
    !WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Helper stream listener to trigger GoRouter refreshes on authentication changes.
class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Riverpod provider containing the GoRouter instance and redirect guarding logic.
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final userAsync = authState;
      if (userAsync.isLoading) return null; // Wait for initial loading
      
      final isLoggedIn = userAsync.value != null;
      final isGoingToSplash = state.matchedLocation == AppRoutes.splash;
      final isGoingToLogin = state.matchedLocation == AppRoutes.login;

      if (!isLoggedIn) {
        // If not logged in and not already going to splash or login, send to login
        if (!isGoingToSplash && !isGoingToLogin) {
          return AppRoutes.login;
        }
      } else {
        // If logged in and going to login or splash, send to dashboard on desktop or onboarding on mobile
        if (isGoingToLogin || isGoingToSplash) {
          return isWindowsDesktop ? AppRoutes.desktopDashboard : AppRoutes.onboarding;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.connect,
        builder: (context, state) => const ConnectScreen(),
      ),
      GoRoute(
        path: AppRoutes.deck,
        builder: (context, state) => const DeckScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.accountSettings,
        builder: (context, state) => const AccountSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.helpSettings,
        builder: (context, state) => const HelpSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.buttonEditor,
        builder: (context, state) {
          final button = state.extra as DeckButton?;
          return ButtonEditorScreen(existingButton: button);
        },
      ),
      GoRoute(
        path: AppRoutes.desktopDashboard,
        builder: (context, state) => const DesktopDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.profiles,
        builder: (context, state) => const ProfilesScreen(),
      ),
      GoRoute(
        path: AppRoutes.monitoring,
        builder: (context, state) => const MonitoringScreen(),
      ),
    ],
  );

  // Listen to auth changes and refresh the router to evaluate the route guards.
  ref.listen(authStateProvider, (previous, next) {
    router.refresh();
  });

  return router;
});
