import '../../../core/api/api_config.dart';
import 'api_profile_repository.dart';
import 'mock_profile_repository.dart';
import 'profile_repository.dart';

/// Poori app mein Profile ka data yahin se milta hai: ProfileService.repo.getProfile()
///
/// BACKEND READY HONE PAR SIRF YEH EK LINE BADLO:
///   static final ProfileRepository repo = ApiProfileRepository();
class ProfileService {
  ProfileService._();

  static final ProfileRepository repo =
      ApiConfig.useMockData ? MockProfileRepository() : ApiProfileRepository();
}
