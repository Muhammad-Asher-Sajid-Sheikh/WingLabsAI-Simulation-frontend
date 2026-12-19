import '../../../core/api/api_client.dart';
import '../../../core/api/local_store.dart';
import '../../courses/data/courses_service.dart';
import '../../courses/models/course_models.dart';
import '../models/home_models.dart';
import 'home_repository.dart';

/// Asli backend se Home.
///
/// Backend se (real):
///   points / streak      -> GET /progress/summary
///   progress, continue,
///   recommended          -> courses (CoursesService.repo -> GET /courses)
///   learning plan        -> continue course ka agla lesson + quiz + project lab
///   AI Assistant         -> POST /ai/ask (current course ke lesson ke context mein)
///
/// Phone par (backend mein planner endpoints nahi hain):
///   Study Planner tasks  -> local storage, user ke hisaab se alag
class ApiHomeRepository implements HomeRepository {
  final ApiClient _api = ApiClient.instance;

  // ---------------------------- stats ----------------------------

  @override
  Future<HomeStats> getStats() async {
    try {
      final r = await Future.wait<dynamic>([
        _api.get('/progress/summary'),
        CoursesService.repo.getCourses(),
      ]);
      final s = r[0] as Map<String, dynamic>;
      final courses = r[1] as List<Course>;
      final mine = courses.where((c) => c.isEnrolled).toList();
      final p = mine.isEmpty
          ? 0.0
          : mine.fold<double>(0, (a, c) => a + c.progress) / mine.length;
      return HomeStats(
        points: ((s['total_points'] as num?) ?? 0).toInt(),
        streak: ((s['current_streak'] as num?) ?? 0).toInt(),
        progress: p.clamp(0.0, 1.0).toDouble(),
      );
    } on ApiException catch (e) {
      throw HomeException(e.message);
    } on CoursesException catch (e) {
      throw HomeException(e.message);
    }
  }

  // ---------------------------- continue + plan ----------------------------

  /// Sab se aage chalta hua (adhura) course, detail (chapters) ke sath.
  Future<Course?> _continueDetail() async {
    try {
      final courses = await CoursesService.repo.getCourses();
      final active = courses
          .where((c) => c.isEnrolled && c.progress < 1)
          .toList()
        ..sort((a, b) => b.progress.compareTo(a.progress));
      if (active.isEmpty) return null;
      return await CoursesService.repo.getCourseDetail(active.first.id);
    } on CoursesException catch (e) {
      throw HomeException(e.message);
    }
  }

  @override
  Future<ContinueCourse?> getContinueCourse() async {
    final c = await _continueDetail();
    if (c == null) return null;
    return ContinueCourse(
      id: c.id,
      title: c.title,
      chapter: c.currentChapter ?? 'Chapter 01',
      progress: c.progress,
      iconKey: c.iconKey,
    );
  }

  @override
  Future<List<PlanItem>> getLearningPlan() async {
    final c = await _continueDetail();
    if (c == null) {
      return const [
        PlanItem(
          id: 'p1',
          type: 'notes',
          title: 'Start your first course',
          subtitle: 'Open the Courses tab and enroll',
        ),
      ];
    }
    final lessons = c.allLessons;
    final next = lessons.where((l) => !l.done).toList();
    final nextTitle = next.isEmpty ? 'Revise ${c.title}' : next.first.title;
    final lessonId = next.isNotEmpty
        ? next.first.id
        : (lessons.isNotEmpty ? lessons.first.id : null);
    return [
      PlanItem(
        id: 'p1',
        type: 'notes',
        title: 'Continue your notes',
        subtitle: nextTitle,
        courseId: c.id,
        courseTitle: c.title,
        lessonId: lessonId,
      ),
      PlanItem(
        id: 'p2',
        type: 'quiz',
        title: 'AI quiz',
        subtitle: 'Fresh MCQs on ${c.title}',
        courseId: c.id,
        courseTitle: c.title,
      ),
      PlanItem(
        id: 'p3',
        type: 'practice',
        title: 'Project lab',
        subtitle: 'Build a mini project for ${c.title}',
        courseId: c.id,
        courseTitle: c.title,
      ),
    ];
  }

  // ---------------------------- recommended ----------------------------

  @override
  Future<List<RecommendedCourse>> getRecommended() async {
    try {
      final courses = await CoursesService.repo.getCourses();
      final fresh = courses.where((c) => !c.isEnrolled).toList();
      final active =
          courses.where((c) => c.isEnrolled && c.progress < 1).toList();
      // finished courses stay visible too (they used to vanish from Home)
      final done = courses.where((c) => c.isEnrolled && c.progress >= 1).toList();
      return [...fresh, ...active, ...done]
          .take(6)
          .map((c) => RecommendedCourse(
                id: c.id,
                title: c.title,
                level: c.level,
                rating: c.rating,
                progress: c.started ? c.progress : null,
                iconKey: c.iconKey,
              ))
          .toList();
    } on CoursesException catch (e) {
      throw HomeException(e.message);
    }
  }

  // ---------------------------- study planner (local) ----------------------------

  String get _tasksKey => 'planner_tasks_${_api.userId ?? 'anon'}';

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<Map<String, dynamic>>> _loadTasks() async {
    final j = await LocalStore.getJson(_tasksKey);
    if (j is! List) return [];
    return j.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _saveTasks(List<Map<String, dynamic>> all) =>
      LocalStore.setJson(_tasksKey, all);

  StudyTask _toTask(Map<String, dynamic> m) => StudyTask.fromJson(m);

  @override
  Future<List<StudyTask>> getStudyTasks(DateTime date) async {
    final key = _dateKey(date);
    final all = await _loadTasks();
    return all.where((m) => m['date'] == key).map(_toTask).toList();
  }

  @override
  Future<StudyTask> setTaskDone(String taskId, bool done) async {
    final all = await _loadTasks();
    final i = all.indexWhere((m) => m['id'] == taskId);
    if (i == -1) throw const HomeException('Task not found.');
    all[i]['done'] = done;
    await _saveTasks(all);
    return _toTask(all[i]);
  }

  @override
  Future<StudyTask> addTask(NewTaskInput input, DateTime date) async {
    final all = await _loadTasks();
    final m = <String, dynamic>{
      'id': 'lt${DateTime.now().microsecondsSinceEpoch}',
      'title': input.title,
      'subject': input.subject,
      'duration_min': input.durationMin,
      'done': false,
      'date': _dateKey(date),
      if (input.courseId != null) 'course_id': input.courseId,
      if (input.lessonId != null) 'lesson_id': input.lessonId,
    };
    all.add(m);
    await _saveTasks(all);
    return _toTask(m);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final all = await _loadTasks();
    all.removeWhere((m) => m['id'] == taskId);
    await _saveTasks(all);
  }

  // ---------------------------- AI assistant ----------------------------

  int? _ctxPage;
  DateTime? _ctxAt;

  /// Backend ka /ai/ask ek lesson (page_id) maangta hai. Hum user ke current
  /// course ka agla lesson context ke taur par bhejte hain.
  Future<int> _contextPageId() async {
    if (_ctxPage != null &&
        _ctxAt != null &&
        DateTime.now().difference(_ctxAt!) < const Duration(minutes: 2)) {
      return _ctxPage!;
    }
    try {
      Course? c = await _continueDetail();
      if (c == null) {
        final all = await CoursesService.repo.getCourses();
        if (all.isEmpty) {
          throw const HomeException(
              'No courses are available yet, so the AI has nothing to teach from.');
        }
        c = await CoursesService.repo.getCourseDetail(all.first.id);
      }
      final lessons = c.allLessons;
      if (lessons.isEmpty) {
        throw const HomeException('This course has no lessons yet.');
      }
      final next = lessons.firstWhere((l) => !l.done, orElse: () => lessons.first);
      _ctxPage = int.parse(next.id);
      _ctxAt = DateTime.now();
      return _ctxPage!;
    } on CoursesException catch (e) {
      throw HomeException(e.message);
    }
  }

  @override
  Future<String> askAssistant(String question) async {
    final pageId = await _contextPageId();
    try {
      final r = (await _api.post(
        '/ai/ask',
        body: {
          'question': question.trim(),
          'page_id': pageId,
          'language': 'english',
        },
        timeout: const Duration(seconds: 90),
      )) as Map<String, dynamic>;
      return (r['result'] as String?) ?? 'Sorry, I could not answer that.';
    } on ApiException catch (e) {
      throw HomeException(e.message);
    }
  }
}
