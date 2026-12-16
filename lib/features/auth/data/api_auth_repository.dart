import '../../../core/api/api_client.dart';
import '../models/auth_user.dart';
import 'auth_repository.dart';

/// Asli backend se auth (FastAPI):
///   POST /auth/register, POST /auth/login -> {access_token}
///   GET  /profile -> naam, email
/// Google sign-in aur password reset ke endpoints backend mein abhi nahi hain.
class ApiAuthRepository implements AuthRepository {
  final ApiClient _api = ApiClient.instance;
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  Future<AuthUser> _loadUser() async {
    final p = (await _api.get('/profile')) as Map<String, dynamic>;
    _api.userId = '${p['id']}';
    return _current = AuthUser(
      uid: '${p['id']}',
      name: ((p['full_name'] ?? '') as String),
      email: p['email'] as String,
    );
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    try {
      final r = (await _api.post('/auth/login', body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      })) as Map<String, dynamic>;
      await _api.setToken(r['access_token'] as String, persist: rememberMe);
      return await _loadUser();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final r = (await _api.post('/auth/register', body: {
        'email': email.trim().toLowerCase(),
        'full_name': name.trim(),
        'password': password,
        'timezone': 'Asia/Karachi',
      })) as Map<String, dynamic>;
      await _api.setToken(r['access_token'] as String);
      return await _loadUser();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    // TODO(backend): Google login endpoint abhi nahi hai.
    throw const AuthException(
        'Google sign-in is not available yet. Please use email and password.');
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    // TODO(backend): password reset endpoint abhi nahi hai.
    throw const AuthException(
        'Password reset is not available yet. Please contact support.');
  }

  @override
  Future<void> logout() async {
    _current = null;
    await _api.setToken(null);
  }

  /// App start par: saved token se user wapas laao (splash se bulaya jata hai).
  @override
  Future<bool> restoreSession() async {
    try {
      await _api.loadToken();
      if (!_api.hasToken) return false;
      await _loadUser();
      return true;
    } on ApiException catch (e) {
      // Sirf token kharab ho to hatao; internet na ho to token rehne do.
      if (e.statusCode == 401) await _api.setToken(null);
      return false;
    } catch (_) {
      return false;
    }
  }
}
