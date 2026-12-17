import '../../auth/data/auth_service.dart';
import '../models/profile_models.dart';
import 'profile_repository.dart';

/// Temporary fake backend (dummy data) taake UI poora test ho sake.
/// Backend ready hone par is file ki jagah ApiProfileRepository lagao
/// (sample neeche comment mein hai).
///
/// Saara dummy data sirf is ek file mein hai - UI mein kahin nahi.
class MockProfileRepository implements ProfileRepository {
  static const _delay = Duration(milliseconds: 600);

  UserProfile? _profile;
  AppSettings _settings = const AppSettings();

  /// Logged-in user ke naam/email se dummy profile banata hai.
  /// Dusra user login ho to naya seed hota hai.
  UserProfile _current() {
    final user = AuthService.repo.currentUser;
    final email = user?.email ?? 'learner@winglabs.app';
    if (_profile == null || _profile!.email != email) {
      _profile = UserProfile(
        id: user?.uid ?? 'mock-user',
        name: user?.name ?? 'Learner',
        email: email,
        university: 'NED University',
        degree: 'BS Software Engineering',
        semester: '2nd Semester',
        learningPreference: 'Visual Learning',
        about: 'Passionate student interested in AI, aerodynamics and '
            'web development.',
        // Home ke dummy stats (1240 points, 7 din streak) se milte hue.
        points: 1240,
        streak: 7,
        coursesCompleted: 2,
        certificates: 1,
      );
    }
    return _profile!;
  }

  @override
  Future<UserProfile> getProfile() async {
    await Future.delayed(_delay);
    return _current();
  }

  @override
  Future<UserProfile> updateProfile(UpdateProfileInput input) async {
    await Future.delayed(_delay);
    return _profile = _current().copyWith(
      name: input.name,
      university: input.university,
      degree: input.degree,
      semester: input.semester,
      learningPreference: input.learningPreference,
      about: input.about,
    );
  }

  @override
  Future<UserProfile> updateAvatar(String avatarKey) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _profile = _current().copyWith(avatarKey: avatarKey);
  }

  @override
  Future<AppSettings> getSettings() async {
    await Future.delayed(_delay);
    return _settings;
  }

  @override
  Future<AppSettings> updateSettings(AppSettings settings) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _settings = settings;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future.delayed(_delay);
    if (currentPassword == newPassword) {
      throw const ProfileException(
          'New password must be different from the current one.');
    }
  }

  @override
  Future<List<DayActivity>> getWeekActivity() async {
    await Future.delayed(const Duration(milliseconds: 250));
    final now = DateTime.now();
    const pts = [4, 0, 6, 2, 0, 8, 3];
    return [
      for (var i = 0; i < 7; i++)
        DayActivity(
            day: DateTime(now.year, now.month, now.day - (6 - i)),
            points: pts[i]),
    ];
  }
}

/* ---------------------------------------------------------------------------
 Real API ka sample (http ya dio, jo bhi use karo):

 class ApiProfileRepository implements ProfileRepository {
   @override
   Future<UserProfile> getProfile() async {
     final res = await api.get('/profile');          // apna http client
     return UserProfile.fromJson(res.data);
   }

   @override
   Future<UserProfile> updateProfile(UpdateProfileInput input) async {
     final res = await api.put('/profile', body: input.toJson());
     return UserProfile.fromJson(res.data);
   }
   ... baaki methods isi tarah. Fail par: throw ProfileException('message');
 }
--------------------------------------------------------------------------- */
