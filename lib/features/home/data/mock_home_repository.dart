import '../../courses/data/courses_service.dart';
import '../models/home_models.dart';
import 'home_repository.dart';

/// Temporary fake backend (dummy data) taake UI poora test ho sake.
/// Backend ready hone par is file ki jagah ApiHomeRepository lagao
/// (sample neeche comment mein hai).
///
/// Saara dummy data sirf is ek file mein hai - UI mein kahin nahi.
class MockHomeRepository implements HomeRepository {
  static const _delay = Duration(milliseconds: 700);

  // Mutable taake checkbox toggle test ho sake.
  final List<StudyTask> _tasks = [
    const StudyTask(
      id: 't1',
      title: 'Revise lift & drag coefficients',
      subject: 'Aerodynamics',
      durationMin: 45,
      done: true,
    ),
    const StudyTask(
      id: 't2',
      title: 'Solve wing loading problems',
      subject: 'Aircraft Performance',
      durationMin: 30,
    ),
    const StudyTask(
      id: 't3',
      title: 'Airfoil theory quiz',
      subject: 'Aerodynamics',
      durationMin: 20,
    ),
  ];

  @override
  Future<HomeStats> getStats() async {
    // Mock: progress Courses ke data se nikalta hai (backend ye khud karega).
    final courses = await CoursesService.repo.getCourses();
    final mine = courses.where((c) => c.isEnrolled).toList();
    final p = mine.isEmpty
        ? 0.0
        : mine.fold<double>(0, (a, c) => a + c.progress) / mine.length;
    return HomeStats(points: 1240, streak: 7, progress: p);
  }

  @override
  Future<ContinueCourse?> getContinueCourse() async {
    // Mock: sab se aage wala in-progress course (Courses ke data se).
    final courses = await CoursesService.repo.getCourses();
    final active = courses
        .where((c) => c.isEnrolled && c.progress > 0 && c.progress < 1)
        .toList()
      ..sort((a, b) => b.progress.compareTo(a.progress));
    if (active.isEmpty) return null;
    final c = active.first;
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
    await Future.delayed(_delay);
    return const [
      PlanItem(
        id: 'p1',
        type: 'notes',
        title: 'AI-generated notes',
        subtitle: "Bernoulli's principle • 12 min read",
      ),
      PlanItem(
        id: 'p2',
        type: 'quiz',
        title: 'Daily AI quiz',
        subtitle: '10 questions',
      ),
      PlanItem(
        id: 'p3',
        type: 'practice',
        title: 'Problem practice',
        subtitle: '3 airfoil problems today',
      ),
    ];
  }

  @override
  Future<List<StudyTask>> getStudyTasks(DateTime date) async {
    await Future.delayed(_delay);
    final want = _key(date);
    final today = _key(DateTime.now());
    return _tasks.where((t) => (_dates[t.id] ?? today) == want).toList();
  }

  @override
  Future<StudyTask> setTaskDone(String taskId, bool done) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final i = _tasks.indexWhere((t) => t.id == taskId);
    if (i == -1) throw const HomeException('Task not found.');
    _tasks[i] = _tasks[i].copyWith(done: done);
    return _tasks[i];
  }

  int _seq = 100;

  // Task kis din ka hai (seed tasks aaj ke hain). Sirf mock ke liye.
  final Map<String, String> _dates = {};
  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<StudyTask> addTask(NewTaskInput input, DateTime date) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final t = StudyTask(
      id: 't${++_seq}',
      title: input.title,
      subject: input.subject,
      durationMin: input.durationMin,
    );
    _tasks.add(t);
    _dates[t.id] = _key(date);
    return t;
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final before = _tasks.length;
    _tasks.removeWhere((t) => t.id == taskId);
    if (_tasks.length == before) throw const HomeException('Task not found.');
  }

  /// Dummy AI jawab: keyword milta ho to uska jawab, warna generic.
  /// Naya dummy jawab chahiye to sirf is map mein line add/delete karo.
  static const Map<String, String> _aiAnswers = {
    'lift':
        'A wing makes lift by turning the air downward. Its curved upper surface speeds the airflow up, so pressure above drops (Bernoulli), while higher pressure below pushes the wing up. By Newton\'s third law, the air pushed down gives an equal upward force on the wing.',
    'bernoulli':
        'Bernoulli\'s principle says that along a streamline, faster-moving air has lower pressure. Over a wing, air moves faster above than below, so the pressure difference helps create lift.',
    'angle of attack':
        'Angle of attack is the angle between the wing\'s chord line and the oncoming air. More angle means more lift, up to the stall angle (about 15 degrees for many airfoils), after which airflow separates and lift drops sharply.',
    'drag':
        'Drag is the force opposing motion through air. The two big parts are parasitic drag (shape and skin friction) and induced drag (a by-product of making lift). Lift-to-drag ratio tells you how efficient a wing is.',
  };

  @override
  Future<String> askAssistant(String question) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final q = question.toLowerCase();
    for (final e in _aiAnswers.entries) {
      if (q.contains(e.key)) return e.value;
    }
    return 'Good question! This is a demo answer from Wing AI. Once the backend is connected, you will get a real, detailed explanation here.';
  }

  @override
  Future<List<RecommendedCourse>> getRecommended() async {
    // Mock: pehle naye courses (rating ke hisaab se), phir chalte hue.
    final courses = await CoursesService.repo.getCourses();
    final fresh = courses.where((c) => !c.isEnrolled).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final active = courses
        .where((c) => c.isEnrolled && c.progress < 1 && c.progress > 0)
        .toList();
    return [...fresh, ...active]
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
  }
}

/* ---------------------------------------------------------------------------
 Real API lagane ka sample (flutter pub add http):

 class ApiHomeRepository implements HomeRepository {
   static const _base = 'https://api.yourdomain.com';

   Future<dynamic> _get(String path) async {
     try {
       final r = await http.get(Uri.parse('$_base$path'),
           headers: {'Authorization': 'Bearer <token>'});
       if (r.statusCode != 200) throw HomeException('Server error (${r.statusCode})');
       return jsonDecode(r.body);
     } on SocketException {
       throw const HomeException('No internet connection.');
     }
   }

   @override
   Future<HomeStats> getStats() async => HomeStats.fromJson(await _get('/home/stats'));

   @override
   Future<List<RecommendedCourse>> getRecommended() async =>
       (await _get('/courses/recommended') as List)
           .map((e) => RecommendedCourse.fromJson(e)).toList();
   ... baaki methods isi tarah.
 }
--------------------------------------------------------------------------- */
