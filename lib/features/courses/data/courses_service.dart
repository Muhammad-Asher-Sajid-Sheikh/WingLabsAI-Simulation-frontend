import 'package:flutter/foundation.dart';
import '../../../core/api/api_config.dart';
import 'api_courses_repository.dart';
import 'courses_repository.dart';
import 'mock_courses_repository.dart';

/// Poori app mein Courses ka data yahin se milta hai:
/// CoursesService.repo.getCourses()
///
/// BACKEND READY HONE PAR SIRF YEH EK LINE BADLO:
///   static final CoursesRepository repo = ApiCoursesRepository();
class CoursesService {
  CoursesService._();

  static final CoursesRepository repo =
      ApiConfig.useMockData ? MockCoursesRepository() : ApiCoursesRepository();

  /// Enroll / bookmark / lesson tick ke baad bajao (notifyChanged), taake
  /// Home aur Courses tab apne aap dobara load ho jayen.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static void notifyChanged() => changes.value++;
}
