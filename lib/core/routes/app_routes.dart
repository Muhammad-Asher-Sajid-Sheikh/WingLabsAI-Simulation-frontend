import 'package:flutter/material.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/about_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/models/profile_models.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/splash/splash_screen.dart';

/// Naya screen add karna ho: 1) name constant banao  2) switch mein case likho.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';
  static const String about = '/about';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _fade(const SplashScreen(), settings);
      case onboarding:
        return _fade(const OnboardingScreen(), settings);
      case login:
        return _fade(const LoginScreen(), settings);
      case signup:
        return _fade(const SignupScreen(), settings);
      case home:
        return _fade(const HomeScreen(), settings);
      case editProfile:
        // Profile tab current profile bhejta hai (arguments) taake form foran dikhe.
        final args = settings.arguments;
        return _fade(
            EditProfileScreen(initial: args is UserProfile ? args : null),
            settings);
      case AppRoutes.settings:
        return _fade(const SettingsScreen(), settings);
      case about:
        return _fade(const AboutScreen(), settings);
      default:
        return _fade(const SplashScreen(), settings);
    }
  }

  static PageRouteBuilder _fade(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
