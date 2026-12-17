import '../models/profile_models.dart';

/// Profile / Settings ka contract. UI sirf is interface se baat karta hai.
///
/// Backend ready hone par is ko implement karo (ApiProfileRepository) aur
/// profile_service.dart mein ek line badlo. Screens ko haath lagane ki
/// zaroorat nahi.
///
/// Har method ke upar ENDPOINT likha hai - yahi list backend team ko dena.
/// Errors ko ProfileException mein convert karke throw karo.
/// (Logout AuthService se hota hai, yahan nahi.)
abstract class ProfileRepository {
  /// ENDPOINT: GET /profile
  /// Response: { "id", "name", "email", "avatar", "university", "degree",
  ///   "semester", "learning_preference", "about",
  ///   "points", "streak", "courses_completed", "certificates" }
  Future<UserProfile> getProfile();

  /// ENDPOINT: PUT /profile
  /// Body: { "name", "university", "degree", "semester",
  ///   "learning_preference", "about" }
  /// Response: updated profile (upar wala object)
  Future<UserProfile> updateProfile(UpdateProfileInput input);

  /// ENDPOINT: PATCH /profile/avatar
  /// Body: { "avatar": "rocket" }
  /// Response: updated profile
  Future<UserProfile> updateAvatar(String avatarKey);

  /// ENDPOINT: GET /settings
  /// Response: { "study_reminders", "achievement_alerts", "course_updates",
  ///   "quiz_reminders": bool, "theme": "light|dark|system" }
  Future<AppSettings> getSettings();

  /// ENDPOINT: PUT /settings
  /// Body: wahi object jo GET se aata hai
  /// Response: saved settings
  Future<AppSettings> updateSettings(AppSettings settings);

  /// ENDPOINT: POST /auth/change-password
  /// Body: { "current_password", "new_password" }
  /// Response: 204 (khali). Galat current password par 400/401 + message.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// ENDPOINT: GET /progress/activity?days=7
  /// Response: [ { "day": "2026-12-17", "points": 6 } ] (purana pehle, aaj aakhir mein)
  /// Profile ka "This week" strip isse banta hai.
  Future<List<DayActivity>> getWeekActivity();
}
