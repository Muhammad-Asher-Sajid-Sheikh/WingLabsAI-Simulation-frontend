import '../models/auth_user.dart';

/// Auth ka contract. UI sirf is interface se baat karta hai.
/// Backend (Firebase / Supabase / apna API) lagana ho to is ko implement karo
/// aur auth_service.dart mein ek line badlo. Screens ko haath lagane ki
/// zaroorat nahi.
abstract class AuthRepository {
  /// Abhi logged-in user (null = koi nahi).
  AuthUser? get currentUser;

  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = true,
  });

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthUser> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  /// Email mein aaye reset token se naya password set karo.
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  Future<void> logout();

  /// App start par saved login wapas laata hai (true = user logged in hai).
  Future<bool> restoreSession();
}
