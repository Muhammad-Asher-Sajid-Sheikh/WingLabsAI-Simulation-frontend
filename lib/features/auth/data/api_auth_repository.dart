import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/api/api_client.dart';
import '../models/auth_user.dart';
import 'auth_repository.dart';

/// Asli backend se auth (FastAPI):
///   POST /auth/register, POST /auth/login -> {access_token}
///   GET  /profile -> naam, email
///   POST /auth/google {id_token}, POST /auth/forgot-password {email},
///   POST /auth/reset-password {token, new_password}
///
/// Google ke liye: flutter run --dart-define=GOOGLE_CLIENT_ID=<web client id>
/// (wahi ID jo backend ki .env mein GOOGLE_CLIENT_ID hai).
class ApiAuthRepository implements AuthRepository {
  final ApiClient _api = ApiClient.instance;
  AuthUser? _current;

  static const String _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static Future<void>? _googleInit;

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

  /// Google se id_token lo (account picker khulta hai).
  Future<String> _googleIdToken() async {
    if (_googleClientId.isEmpty) {
      throw const AuthException(
          'Google sign-in is not set up yet (missing GOOGLE_CLIENT_ID).');
    }
    try {
      _googleInit ??= GoogleSignIn.instance
          .initialize(serverClientId: _googleClientId);
      await _googleInit;
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException('Google did not return a sign-in token.');
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException('Google sign-in was cancelled.');
      }
      throw AuthException(
          'Google failed: ${e.code.name} | ${e.description ?? ''}');
    }
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    final idToken = await _googleIdToken();
    try {
      final r = (await _api.post('/auth/google', body: {
        'id_token': idToken,
      })) as Map<String, dynamic>;
      await _api.setToken(r['access_token'] as String);
      return await _loadUser();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _api.post('/auth/forgot-password',
          body: {'email': email.trim().toLowerCase()});
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      await _api.post('/auth/reset-password',
          body: {'token': token.trim(), 'new_password': newPassword});
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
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
