import '../../../core/api/api_client.dart';
import '../../../core/api/local_store.dart';
import '../models/course_models.dart';
import 'courses_repository.dart';

/// Asli backend se courses (W3Schools-style notes).
///
/// Mapping (backend -> app):
///   course.slug            -> Course.id   (har URL slug se chalta hai)
///   module                 -> chapter
///   page                   -> lesson (id = page id, done = is_read)
///   POST /progress/pages/{id}/read -> lesson "done" (+2 points)
///
/// Backend mein nahi (isliye app khud banati hai):
///   category / level / icon  -> title ke keywords se
///   rating                   -> 0 (UI mein chhup jata hai)
///   duration                 -> pages x 10 min (andaza)
///   bookmark                 -> phone ki local storage
///   is_enrolled (list mein)  -> progress > 0 ya local record
class ApiCoursesRepository implements CoursesRepository {
  final ApiClient _api = ApiClient.instance;

  static const int _minPerPage = 10;

  // ---- chhota cache: Home ek saath kai baar getCourses bulata hai ----
  Future<List<Course>>? _listFuture;
  DateTime? _listAt;
  bool? _listHadToken;

  void _invalidate() {
    _listFuture = null;
    _listAt = null;
  }

  String get _uid => _api.userId ?? 'anon';
  String get _bookmarkKey => 'bookmarks_$_uid';
  String get _enrolledKey => 'enrolled_$_uid';

  Future<Set<String>> _loadSet(String key) async {
    final j = await LocalStore.getJson(key);
    return j is List ? j.map((e) => '$e').toSet() : <String>{};
  }

  Future<void> _saveSet(String key, Set<String> s) =>
      LocalStore.setJson(key, s.toList());

  Future<void> _rememberEnrolled(String slug) async {
    final s = await _loadSet(_enrolledKey);
    if (s.add(slug)) await _saveSet(_enrolledKey, s);
  }

  // ---------------------------- list ----------------------------

  @override
  Future<List<Course>> getCourses() {
    final fresh = _listFuture != null &&
        _listAt != null &&
        _listHadToken == _api.hasToken &&
        DateTime.now().difference(_listAt!) < const Duration(seconds: 5);
    if (fresh) return _listFuture!;
    _listAt = DateTime.now();
    _listHadToken = _api.hasToken;
    final f = _fetchList();
    _listFuture = f;
    f.catchError((_) {
      _invalidate();
      return <Course>[];
    });
    return f;
  }

  Future<List<Course>> _fetchList() async {
    try {
      final r = await Future.wait<dynamic>([
        _api.get('/courses'),
        _loadSet(_bookmarkKey),
        _loadSet(_enrolledKey),
      ]);
      final list = r[0] as List;
      final bookmarks = r[1] as Set<String>;
      final enrolled = r[2] as Set<String>;
      return list
          .map((e) => _fromList(e as Map<String, dynamic>, bookmarks, enrolled))
          .toList();
    } on ApiException catch (e) {
      throw CoursesException(e.message);
    }
  }

  Course _fromList(
      Map<String, dynamic> j, Set<String> bookmarks, Set<String> enrolled) {
    final slug = j['slug'] as String;
    final title = j['title'] as String;
    final total = ((j['total_pages'] as num?) ?? 0).toInt();
    final done = ((j['completed_pages'] as num?) ?? 0).toInt();
    final pct = ((j['progress_percent'] as num?) ?? 0).toInt();
    return Course(
      id: slug,
      title: title,
      description: (j['description'] as String?) ?? '',
      category: _category(title),
      level: 'Beginner',
      rating: 0,
      ratingCount: 0,
      durationMin: total * _minPerPage,
      lessonCount: total,
      iconKey: _icon(title),
      instructorName: 'WingLabs AI',
      instructorTitle: 'AI-generated course',
      isEnrolled: done > 0 || enrolled.contains(slug),
      isBookmarked: bookmarks.contains(slug),
      progress: pct / 100.0,
    );
  }

  // ---------------------------- detail ----------------------------

  @override
  Future<Course> getCourseDetail(String id) async {
    try {
      final r = await Future.wait<dynamic>([
        _api.get('/courses/$id'),
        _loadSet(_bookmarkKey),
      ]);
      final j = r[0] as Map<String, dynamic>;
      final bookmarks = r[1] as Set<String>;
      final slug = j['slug'] as String;
      final title = j['title'] as String;
      final total = ((j['total_pages'] as num?) ?? 0).toInt();
      final doneCount = ((j['completed_pages'] as num?) ?? 0).toInt();
      final enrolled = (j['is_enrolled'] as bool?) ?? false;
      if (enrolled || doneCount > 0) await _rememberEnrolled(slug);

      final modules = ((j['modules'] as List?) ?? []);
      final chapters = <CourseChapter>[];
      String? current;
      for (int i = 0; i < modules.length; i++) {
        final m = modules[i] as Map<String, dynamic>;
        final pages = ((m['pages'] as List?) ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        chapters.add(CourseChapter(
          id: '${m['id']}',
          title: m['title'] as String,
          lessons: [
            for (final p in pages)
              CourseLesson(
                id: '${p['id']}',
                title: p['title'] as String,
                durationMin: _minPerPage,
                type: 'notes',
                done: p['is_read'] == true,
              ),
          ],
        ));
        final hasUnread = pages.any((p) => p['is_read'] != true);
        if (current == null && hasUnread && doneCount > 0) {
          current =
              'Chapter ${(i + 1).toString().padLeft(2, '0')} • ${m['title']}';
        }
      }

      return Course(
        id: slug,
        title: title,
        description: (j['description'] as String?) ?? '',
        category: _category(title),
        level: 'Beginner',
        rating: 0,
        ratingCount: 0,
        durationMin: total * _minPerPage,
        lessonCount: total,
        iconKey: _icon(title),
        instructorName: 'WingLabs AI',
        instructorTitle: 'AI-generated course',
        whatYouLearn: chapters.map((c) => c.title).take(6).toList(),
        isEnrolled: enrolled || doneCount > 0,
        isBookmarked: bookmarks.contains(slug),
        progress: ((j['progress_percent'] as num?) ?? 0).toInt() / 100.0,
        currentChapter: current,
        chapters: chapters,
      );
    } on ApiException catch (e) {
      throw CoursesException(e.message);
    }
  }

  // ---------------------------- actions ----------------------------

  @override
  Future<Course> enroll(String id) async {
    try {
      await _api.post('/courses/$id/enroll');
    } on ApiException catch (e) {
      throw CoursesException(e.message);
    }
    await _rememberEnrolled(id);
    _invalidate();
    return getCourseDetail(id);
  }

  @override
  Future<Course> setBookmark(String id, bool bookmarked) async {
    final s = await _loadSet(_bookmarkKey);
    if (bookmarked) {
      s.add(id);
    } else {
      s.remove(id);
    }
    await _saveSet(_bookmarkKey, s);
    _invalidate();
    return getCourseDetail(id);
  }

  @override
  Future<Course> setLessonDone(
      String courseId, String lessonId, bool done) async {
    // Backend sirf "read" mark karta hai (+2 points pehli baar). Un-read nahi.
    if (done) {
      try {
        await _api.post('/progress/pages/$lessonId/read');
      } on ApiException catch (e) {
        throw CoursesException(e.message);
      }
      await _rememberEnrolled(courseId);
    }
    _invalidate();
    return getCourseDetail(courseId);
  }

  // ---------------------------- achievements ----------------------------

  static const _thresholds = [0, 20, 60, 120, 250];
  static const _levelNames = [
    'Beginner',
    'Learner',
    'Intermediate',
    'Advanced',
    'Expert'
  ];

  @override
  Future<AchievementsData> getAchievements() async {
    try {
      final r = await Future.wait<dynamic>([
        _api.get('/progress/summary'),
        _api.get('/progress/activity', query: {'days': '7'}),
        _api.get('/quiz/history').catchError((_) => null),
        _api.get('/certificates').catchError((_) => null),
      ]);
      final s = r[0] as Map<String, dynamic>;
      final activity = (r[1] as List?) ?? [];
      final quizzes = r[2] is List ? r[2] as List : <dynamic>[];
      final certs = r[3] is List ? (r[3] as List).length : 0;

      final points = ((s['total_points'] as num?) ?? 0).toInt();
      final streak = ((s['current_streak'] as num?) ?? 0).toInt();
      final longest = ((s['longest_streak'] as num?) ?? 0).toInt();
      final pages = ((s['pages_read'] as num?) ?? 0).toInt();
      final courses = (s['courses'] as List?) ?? [];
      final completed =
          courses.where((c) => c is Map && c['is_completed'] == true).length;

      // Level (backend ke thresholds: 0, 20, 60, 120, 250 points)
      int lvl = 0;
      for (int i = 0; i < _thresholds.length; i++) {
        if (points >= _thresholds[i]) lvl = i;
      }
      final isTop = lvl == _thresholds.length - 1;

      // Weekly minutes (Mon..Sun). Backend points/day deta hai, 2 points =
      // 1 page = andaze se 10 min.
      final weekly = List<int>.filled(7, 0);
      for (final a in activity) {
        if (a is! Map) continue;
        final d = DateTime.tryParse('${a['day']}');
        if (d == null) continue;
        weekly[d.weekday - 1] = ((a['points'] as num?) ?? 0).toInt() ~/ 2 * _minPerPage;
      }

      final goodQuizzes = quizzes.where((q) {
        if (q is! Map) return false;
        final total = ((q['total'] as num?) ?? 0).toInt();
        final score = ((q['score'] as num?) ?? 0).toInt();
        return q['submitted'] == true && total > 0 && score / total >= 0.9;
      }).length;
      final submittedQuizzes =
          quizzes.where((q) => q is Map && q['submitted'] == true).length;

      double p(num value, num goal) =>
          goal <= 0 ? 0.0 : (value / goal).clamp(0.0, 1.0).toDouble();

      // Quiz history se (purane se naye tak) naye badges.
      final done = quizzes
          .whereType<Map>()
          .where((q) => q['submitted'] == true && ((q['total'] as num?) ?? 0) > 0)
          .toList()
        ..sort((a, b) => (a['attempt_id'] as num).compareTo(b['attempt_id'] as num));
      int correct = 0, answered = 0, perfect = 0, hard = 0, expert = 0;
      int run = 0, bestRun = 0;
      bool low = false, comeback = false;
      final subjects = <Object?>{};
      for (final q in done) {
        final sc = (q['score'] as num).toInt();
        final tot = (q['total'] as num).toInt();
        final level = ((q['difficulty'] as num?) ?? 1).toInt();
        final ratio = sc / tot;
        correct += sc;
        answered += tot;
        subjects.add(q['course_id']);
        if (sc == tot && tot >= 3) perfect++;
        if (level >= 4 && ratio >= 0.7) hard++;
        if (level >= 5 && ratio >= 0.8) expert++;
        run = ratio >= 0.8 ? run + 1 : 0;
        if (run > bestRun) bestRun = run;
        if (ratio < 0.5) low = true;
        if (low && ratio >= 0.8) comeback = true;
      }
      AchievementBadge badge(String id, String title, String description,
              String icon, int tier, int value, int goal) =>
          AchievementBadge(
              id: id,
              title: title,
              description: description,
              iconKey: icon,
              tier: tier,
              unlocked: value >= goal,
              progress: p(value, goal));

      final badges = [
        badge('n1', 'Sharp Shooter', 'Get a perfect quiz score', 'compass', 0, perfect, 1),
        badge('n2', 'Flawless Five', 'Get 5 perfect scores', 'compass', 2, perfect, 5),
        badge('n3', 'Hard Mode', 'Score 70%+ on a level 4 quiz', 'engine', 1, hard, 1),
        badge('n4', 'Expert Slayer', 'Score 80%+ on 3 level 5 quizzes', 'rocket', 2, expert, 3),
        badge('n5', 'Question Hunter', 'Answer 50 questions correctly', 'speed', 1, correct, 50),
        badge('n6', 'Fresh Explorer', 'Face 200 new questions', 'air', 2, answered, 200),
        badge('n7', 'Hot Streak', '3 quizzes in a row at 80%+', 'fire', 1, bestRun, 3),
        badge('n8', 'Comeback', 'Bounce from under 50% to 80%+', 'jet', 0, comeback ? 1 : 0, 1),
        badge('n9', 'All-Rounder', 'Take quizzes in 3 courses', 'structures', 1, subjects.length, 3),
        AchievementBadge(
            id: 'b1',
            title: 'First Page',
            description: 'Read your first lesson',
            iconKey: 'wing',
            unlocked: pages >= 1,
            progress: p(pages, 1)),
        AchievementBadge(
            id: 'b2',
            title: '3-Day Streak',
            description: 'Study 3 days in a row',
            iconKey: 'fire',
            unlocked: longest >= 3,
            progress: p(longest, 3)),
        AchievementBadge(
            id: 'b3',
            title: '7-Day Streak',
            description: 'Study 7 days in a row',
            iconKey: 'fire',
            unlocked: longest >= 7,
            progress: p(longest, 7)),
        AchievementBadge(
            id: 'b4',
            title: 'Page Turner',
            description: 'Read 25 lessons',
            iconKey: 'code',
            unlocked: pages >= 25,
            progress: p(pages, 25)),
        AchievementBadge(
            id: 'b5',
            title: 'Quiz Starter',
            description: 'Finish your first AI quiz',
            iconKey: 'quiz',
            unlocked: submittedQuizzes >= 1,
            progress: p(submittedQuizzes, 1)),
        AchievementBadge(
            id: 'b6',
            title: 'Quiz Master',
            description: 'Score 90%+ in 3 quizzes',
            iconKey: 'quiz',
            unlocked: goodQuizzes >= 3,
            progress: p(goodQuizzes, 3)),
        AchievementBadge(
            id: 'b7',
            title: 'Course Finisher',
            description: 'Complete a whole course',
            iconKey: 'trophy',
            unlocked: completed >= 1,
            progress: completed >= 1 ? 1.0 : 0.0),
        AchievementBadge(
            id: 'b8',
            title: 'Certified',
            description: 'Earn a course certificate',
            iconKey: 'calendar',
            unlocked: certs >= 1,
            progress: p(certs, 1)),
      ];

      return AchievementsData(
        points: points,
        level: lvl + 1,
        levelName: _levelNames[lvl],
        currentLevelPoints: _thresholds[lvl],
        nextLevelPoints: isTop ? _thresholds[lvl] : _thresholds[lvl + 1],
        streak: streak,
        longestStreak: longest,
        weeklyMinutes: weekly,
        badges: badges,
      );
    } on ApiException catch (e) {
      throw CoursesException(e.message);
    }
  }

  // ---------------------------- helpers ----------------------------

  static String _category(String title) {
    final t = title.toLowerCase();
    const aero = [
      'aero', 'flight', 'aircraft', 'airplane', 'wing', 'airfoil', 'rocket',
      'space', 'orbit', 'drone', 'uav', 'jet', 'propulsion', 'avionic',
      'aviation', 'helicopter', 'rotor',
    ];
    const code = [
      'python', 'java', 'code', 'coding', 'program', 'sql', 'html', 'css',
      'web', 'data', 'javascript', 'c++', 'flutter',
    ];
    if (aero.any(t.contains)) return 'Aerospace';
    if (code.any(t.contains)) return 'Programming';
    return 'General';
  }

  static String _icon(String title) {
    final t = title.toLowerCase();
    bool has(List<String> k) => k.any(t.contains);
    if (has(['rocket', 'space', 'orbit'])) return 'rocket';
    if (has(['drone', 'uav'])) return 'drone';
    if (has(['jet', 'propulsion', 'engine'])) return 'engine';
    if (has(['avionic', 'navigation'])) return 'avionics';
    if (has(['cfd', 'fluid'])) return 'cfd';
    if (has(['structure', 'material'])) return 'structures';
    if (has(['aero', 'airfoil', 'flow'])) return 'air';
    if (has(['flight', 'aircraft', 'airplane', 'wing', 'aviation'])) {
      return 'wing';
    }
    if (has(['python', 'java', 'code', 'program', 'sql', 'html', 'css', 'web'])) {
      return 'code';
    }
    return 'book';
  }
}
