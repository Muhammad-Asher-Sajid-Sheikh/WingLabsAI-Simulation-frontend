import '../models/course_models.dart';

/// Courses ka contract. UI sirf is interface se baat karta hai.
///
/// Backend ready hone par is ko implement karo (ApiCoursesRepository) aur
/// courses_service.dart mein ek line badlo. Screens ko haath lagane ki
/// zaroorat nahi.
///
/// Har method ke upar ENDPOINT likha hai - yahi list PDF mein bhi hai.
/// Errors ko CoursesException mein convert karke throw karo.
///
/// NOTE: Study Planner se jurne ke liye alag endpoint nahi chahiye. Courses
/// screens wahi purana HomeRepository.addTask (POST /study-planner/tasks)
/// use karti hain, bas body mein optional course_id / lesson_id aate hain.
abstract class CoursesRepository {
  /// ENDPOINT: GET /courses
  /// Response: [ course ] - list mein "chapters" nahi hote (halka rakho).
  /// Har course mein user ka apna "is_enrolled", "is_bookmarked", "progress"
  /// hona chahiye. Search/filter abhi app mein local hota hai; catalogue bara
  /// ho to ?q=&category=&level=&page= baad mein laga sakte ho.
  Future<List<Course>> getCourses();

  /// ENDPOINT: GET /courses/{id}
  /// Response: course + "chapters": [ { "id", "title", "lessons": [
  ///   { "id", "title", "duration_min", "type", "done" } ] } ]
  Future<Course> getCourseDetail(String id);

  /// ENDPOINT: POST /courses/{id}/enroll
  /// Response: updated course detail (is_enrolled = true)
  Future<Course> enroll(String id);

  /// ENDPOINT: PUT /courses/{id}/bookmark
  /// Body: { "bookmarked": true }
  /// Response: updated course detail
  Future<Course> setBookmark(String id, bool bookmarked);

  /// ENDPOINT: PATCH /courses/{courseId}/lessons/{lessonId}
  /// Body: { "done": true }
  /// Response: updated course detail (progress naya hisaab ke sath)
  Future<Course> setLessonDone(String courseId, String lessonId, bool done);

  /// ENDPOINT: GET /achievements
  /// Response: { "points", "level", "level_name", "current_level_points",
  ///   "next_level_points", "streak", "longest_streak",
  ///   "weekly_minutes": [7 ints, Mon..Sun],
  ///   "badges": [ { "id", "title", "description", "icon", "unlocked",
  ///   "progress": 0.0-1.0 } ] }
  Future<AchievementsData> getAchievements();
}
