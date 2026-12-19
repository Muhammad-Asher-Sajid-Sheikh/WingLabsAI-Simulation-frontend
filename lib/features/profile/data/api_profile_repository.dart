import '../../../core/api/api_client.dart';
import '../../../core/api/local_store.dart';
import '../models/profile_models.dart';
import 'profile_repository.dart';

/// Asli backend se profile.
///  Backend se: GET/PATCH /profile (naam, points, streak),
///              GET /progress/summary (courses completed), GET /certificates (count)
///  Phone par save (backend mein field nahi): avatar, university, degree,
///              semester, learning preference, about, settings (theme/switches)
class ApiProfileRepository implements ProfileRepository {
  final ApiClient _api = ApiClient.instance;

  String get _extraKey => 'profile_extra_${_api.userId ?? 'anon'}';
  static const _settingsKey = 'app_settings';

  Future<Map<String, dynamic>> _extra() async {
    final j = await LocalStore.getJson(_extraKey);
    return j is Map ? Map<String, dynamic>.from(j) : <String, dynamic>{};
  }

  Future<void> _saveExtra(Map<String, dynamic> extra) =>
      LocalStore.setJson(_extraKey, extra);

  Future<UserProfile> _build() async {
    try {
      final r = await Future.wait<dynamic>([
        _api.get('/profile'),
        _api.get('/progress/summary').catchError((_) => null),
        _api.get('/certificates').catchError((_) => null),
      ]);
      final p = r[0] as Map<String, dynamic>;
      _api.userId = '${p['id']}';
      final summary = r[1];
      final certs = r[2];
      final extra = await _extra();

      int completed = 0;
      if (summary is Map && summary['courses'] is List) {
        completed = (summary['courses'] as List)
            .where((c) => c is Map && c['is_completed'] == true)
            .length;
      }

      return UserProfile(
        id: '${p['id']}',
        name: (p['full_name'] ?? '') as String,
        email: p['email'] as String,
        avatarKey: (extra['avatar'] as String?) ?? 'initial',
        university: (extra['university'] as String?) ?? '',
        degree: (extra['degree'] as String?) ?? '',
        semester: (extra['semester'] as String?) ?? '',
        learningPreference: (extra['learning_preference'] as String?) ?? '',
        about: (extra['about'] as String?) ?? '',
        points: ((p['total_points'] as num?) ?? 0).toInt(),
        streak: ((p['current_streak'] as num?) ?? 0).toInt(),
        coursesCompleted: completed,
        certificates: certs is List ? certs.length : 0,
      );
    } on ApiException catch (e) {
      throw ProfileException(e.message);
    }
  }

  @override
  Future<UserProfile> getProfile() => _build();

  @override
  Future<UserProfile> updateProfile(UpdateProfileInput input) async {
    try {
      // Naam backend mein jata hai (certificate isi naam se banta hai).
      await _api.patch('/profile', body: {'full_name': input.name.trim()});
    } on ApiException catch (e) {
      throw ProfileException(e.message);
    }
    final extra = await _extra();
    extra['university'] = input.university;
    extra['degree'] = input.degree;
    extra['semester'] = input.semester;
    extra['learning_preference'] = input.learningPreference;
    extra['about'] = input.about;
    await _saveExtra(extra);
    return _build();
  }

  @override
  Future<UserProfile> updateAvatar(String avatarKey) async {
    final extra = await _extra();
    extra['avatar'] = avatarKey;
    await _saveExtra(extra);
    return _build();
  }

  @override
  Future<AppSettings> getSettings() async {
    final j = await LocalStore.getJson(_settingsKey);
    if (j is Map) return AppSettings.fromJson(Map<String, dynamic>.from(j));
    return const AppSettings();
  }

  @override
  Future<AppSettings> updateSettings(AppSettings settings) async {
    await LocalStore.setJson(_settingsKey, settings.toJson());
    return settings;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _api.post('/auth/change-password', body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });
    } on ApiException catch (e) {
      throw ProfileException(e.message);
    }
  }

  @override
  Future<List<DayActivity>> getWeekActivity() async {
    try {
      final r = await _api.get('/progress/activity', query: {'days': '7'});
      if (r is! List) return const [];
      return r
          .whereType<Map>()
          .map((e) => DayActivity.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on ApiException catch (e) {
      throw ProfileException(e.message);
    }
  }
}
