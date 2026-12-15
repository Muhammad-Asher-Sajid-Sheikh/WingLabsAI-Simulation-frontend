import '../models/home_models.dart';

/// Home screen ka contract. UI sirf is interface se baat karta hai.
///
/// Backend ready hone par is ko implement karo (ApiHomeRepository) aur
/// home_service.dart mein ek line badlo. Screens ko haath lagane ki
/// zaroorat nahi.
///
/// Har method ke upar ENDPOINT likha hai - yahi list PDF mein jayegi.
/// Errors ko HomeException mein convert karke throw karo.
abstract class HomeRepository {
  /// ENDPOINT: GET /home/stats
  /// Response: { "points": 1240, "streak": 7, "progress": 0.68 }
  Future<HomeStats> getStats();

  /// ENDPOINT: GET /home/continue-course
  /// Response: course object, ya null/404 agar koi course start nahi.
  Future<ContinueCourse?> getContinueCourse();

  /// ENDPOINT: GET /home/learning-plan
  /// Response: [ { "id", "type": "notes|quiz|practice", "title", "subtitle" } ]
  Future<List<PlanItem>> getLearningPlan();

  /// ENDPOINT: GET /study-planner/tasks?date=YYYY-MM-DD
  /// Response: [ { "id", "title", "subject", "duration_min", "done" } ]
  Future<List<StudyTask>> getStudyTasks(DateTime date);

  /// ENDPOINT: PATCH /study-planner/tasks/{id}
  /// Body: { "done": true }
  /// Response: updated task
  Future<StudyTask> setTaskDone(String taskId, bool done);

  /// ENDPOINT: POST /study-planner/tasks
  /// Body: { "title", "subject", "duration_min", "date": "YYYY-MM-DD" }
  /// Response: created task { "id", "title", "subject", "duration_min", "done" }
  Future<StudyTask> addTask(NewTaskInput input, DateTime date);

  /// ENDPOINT: DELETE /study-planner/tasks/{id}
  /// Response: 204 (khali)
  Future<void> deleteTask(String taskId);

  /// ENDPOINT: POST /ai/ask
  /// Body: { "question": "..." }
  /// Response: { "answer": "..." }
  Future<String> askAssistant(String question);

  /// ENDPOINT: GET /courses/recommended
  /// Response: [ { "id", "title", "level", "rating", "progress", "icon" } ]
  Future<List<RecommendedCourse>> getRecommended();
}
