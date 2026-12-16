import 'package:flutter/foundation.dart';
import '../../../core/api/api_config.dart';
import '../models/home_models.dart';
import 'api_home_repository.dart';
import 'home_repository.dart';
import 'mock_home_repository.dart';

/// Poori app mein Home ka data yahin se milta hai: HomeService.repo.getStats()
///
/// BACKEND READY HONE PAR SIRF YEH EK LINE BADLO:
///   static final HomeRepository repo = ApiHomeRepository();
class HomeService {
  HomeService._();

  static final HomeRepository repo =
      ApiConfig.useMockData ? MockHomeRepository() : ApiHomeRepository();

  /// Doosri screen (jaise Courses) planner mein task daale to notifyChanged()
  /// bajao, Home tab apne aap tasks dobara load kar leta hai.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static void notifyChanged() => changes.value++;

  /// Home ke saare section ek saath load karta hai (parallel calls).
  static Future<HomeData> loadAll() async {
    try {
      final results = await Future.wait<dynamic>([
        repo.getStats(),
        repo.getContinueCourse(),
        repo.getLearningPlan(),
        repo.getStudyTasks(DateTime.now()),
        repo.getRecommended(),
      ]);
      return HomeData(
        stats: results[0] as HomeStats,
        continueCourse: results[1] as ContinueCourse?,
        plan: results[2] as List<PlanItem>,
        tasks: results[3] as List<StudyTask>,
        recommended: results[4] as List<RecommendedCourse>,
      );
    } on HomeException {
      rethrow;
    } catch (_) {
      throw const HomeException('Something went wrong. Please try again.');
    }
  }
}
