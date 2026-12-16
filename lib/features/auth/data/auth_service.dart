import 'auth_repository.dart';
import '../../../core/api/api_config.dart';
import 'api_auth_repository.dart';
import 'mock_auth_repository.dart';

/// Poori app mein auth yahin se milta hai: AuthService.repo.login(...)
///
/// Backend jura hua hai (ApiAuthRepository). Dummy data chahiye to:
///   flutter run --dart-define=USE_MOCK=true
class AuthService {
  AuthService._();

  static final AuthRepository repo =
      ApiConfig.useMockData ? MockAuthRepository() : ApiAuthRepository();
}
