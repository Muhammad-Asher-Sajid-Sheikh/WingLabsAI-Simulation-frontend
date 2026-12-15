import 'auth_repository.dart';
import 'mock_auth_repository.dart';

/// Poori app mein auth yahin se milta hai: AuthService.repo.login(...)
///
/// BACKEND READY HONE PAR SIRF YEH EK LINE BADLO:
///   static final AuthRepository repo = FirebaseAuthRepository();
class AuthService {
  AuthService._();

  static final AuthRepository repo = MockAuthRepository();
}
