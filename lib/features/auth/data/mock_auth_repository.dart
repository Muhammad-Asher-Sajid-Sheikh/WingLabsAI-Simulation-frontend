import '../models/auth_user.dart';
import 'auth_repository.dart';

/// Temporary fake backend taake UI poora test ho sake.
/// Backend ready hone par is file ki jagah real repository lagao
/// (firebase_auth_repository.dart ka sample neeche comment mein hai).
///
/// Behaviour:
/// - Signup: email already registered ho to error, warna user ban jata hai.
/// - Login: registered user ho to password check hota hai, warna (testing ke
///   liye) koi bhi valid email/password chal jata hai.
class MockAuthRepository implements AuthRepository {
  final Map<String, _Account> _accounts = {};
  AuthUser? _current;

  static const _delay = Duration(milliseconds: 1200);

  @override
  AuthUser? get currentUser => _current;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    await Future.delayed(_delay);
    final key = email.trim().toLowerCase();
    final account = _accounts[key];
    if (account != null) {
      if (account.password != password) {
        throw const AuthException('Incorrect email or password.');
      }
      return _current = account.user;
    }
    final name = _nameFromEmail(key);
    return _current = AuthUser(uid: 'mock-$key', name: name, email: key);
  }

  @override
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future.delayed(_delay);
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthException('This email is already registered. Try logging in.');
    }
    final user = AuthUser(uid: 'mock-$key', name: name.trim(), email: key);
    _accounts[key] = _Account(user, password);
    return _current = user;
  }

  @override
  Future<bool> restoreSession() async => false;

  @override
  Future<AuthUser> signInWithGoogle() async {
    await Future.delayed(_delay);
    return _current = const AuthUser(
      uid: 'mock-google',
      name: 'Google User',
      email: 'google.user@gmail.com',
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await Future.delayed(_delay);
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await Future.delayed(_delay);
  }

  @override
  Future<void> logout() async {
    _current = null;
  }

  String _nameFromEmail(String email) {
    final base = email.split('@').first;
    if (base.isEmpty) return 'Learner';
    return base[0].toUpperCase() + base.substring(1);
  }
}

class _Account {
  final AuthUser user;
  final String password;
  _Account(this.user, this.password);
}

/* ---------------------------------------------------------------------------
 Firebase lagane ka sample (flutter pub add firebase_core firebase_auth google_sign_in):

 class FirebaseAuthRepository implements AuthRepository {
   final _auth = FirebaseAuth.instance;

   @override
   AuthUser? get currentUser => _map(_auth.currentUser);

   @override
   Future<AuthUser> login({required String email, required String password, bool rememberMe = true}) async {
     try {
       final c = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
       return _map(c.user)!;
     } on FirebaseAuthException catch (e) {
       throw AuthException(_msg(e.code));
     }
   }
   ... baaki methods isi tarah; _map() FirebaseUser ko AuthUser mein badalta hai.
 }
--------------------------------------------------------------------------- */
