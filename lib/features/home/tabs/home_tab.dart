import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/background_blobs.dart';
import '../../../core/widgets/wing_logo.dart';
import '../../auth/data/auth_service.dart';
import '../../courses/course_detail_screen.dart';
import '../../courses/data/courses_service.dart';
import '../../courses/lesson_screen.dart';
import '../../projects/project_lab_screen.dart';
import '../../puzzle/data/puzzle_service.dart';
import '../../puzzle/widgets/puzzle_home_card.dart';
import '../../quiz/quiz_screen.dart';
import '../../time_travel/widgets/time_travel_home_card.dart';
import '../data/home_service.dart';
import '../models/home_models.dart';
import '../widgets/add_task_sheet.dart';
import '../widgets/ai_assistant_card.dart';
import '../widgets/ai_chat_sheet.dart';
import '../widgets/course_cards.dart';
import '../widgets/focus_timer_sheet.dart';
import '../widgets/home_common.dart';
import '../widgets/home_effects.dart';
import '../widgets/home_interactive.dart';
import '../widgets/home_explore.dart';
import '../../activity/activity_screen.dart';
import '../../simulation/simulation_screen.dart';
import '../../courses/achievements_screen.dart';
import '../../courses/study_lab/lab_chat_screen.dart';
import '../../courses/study_lab/lab_models.dart';
import '../widgets/progress_ring.dart';
import '../widgets/rank_home_card.dart';
import '../widgets/stat_sheets.dart';
import '../widgets/study_planner_card.dart';

/// Dashboard ka Home tab.
/// Data HomeService.repo se aata hai (abhi dummy). Backend lagane par is
/// file ko haath lagane ki zaroorat nahi.
///
/// Tab indexes: 0 = Home, 1 = Courses, 2 = Profile.
class HomeTab extends StatefulWidget {
  final ValueChanged<int> onTabChange;
  const HomeTab({super.key, required this.onTabChange});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  HomeData? _data;
  List<StudyTask> _tasks = [];
  String? _error;
  bool _loading = true;

  final ScrollController _scroll = ScrollController();
  bool _showTop = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.hasClients && _scroll.offset > 420;
      if (show != _showTop) setState(() => _showTop = show);
    });
    // Courses / planner kisi aur screen se badle to Home dobara load ho.
    HomeService.changes.addListener(_onExternalChange);
    CoursesService.changes.addListener(_onExternalChange);
    _load();
  }

  void _onExternalChange() {
    if (mounted) _load(silent: true);
  }

  @override
  void dispose() {
    HomeService.changes.removeListener(_onExternalChange);
    CoursesService.changes.removeListener(_onExternalChange);
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    HapticFeedback.selectionClick();
    _scroll.animateTo(0,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await HomeService.loadAll();
      if (!mounted) return;
      setState(() {
        _data = d;
        _tasks = List<StudyTask>.from(d.tasks);
        _loading = false;
        _error = null;
      });
    } on HomeException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// Task tick: pehle UI foran badalta hai, phir backend ko batata hai.
  /// Fail ho jaye to wapas purani halat.
  Future<void> _toggleTask(StudyTask task, bool done) async {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i == -1) return;
    HapticFeedback.selectionClick();
    setState(() => _tasks[i] = task.copyWith(done: done));
    try {
      await HomeService.repo.setTaskDone(task.id, done);
    } catch (_) {
      if (!mounted) return;
      setState(() => _tasks[i] = task);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Could not update task. Try again.')));
    }
  }

  /// "+" dabane par sheet khulti hai, phir task backend (repo) mein add hota hai.
  Future<void> _addTask() async {
    final input = await showAddTaskSheet(context);
    if (input == null || !mounted) return;
    try {
      final t = await HomeService.repo.addTask(input, DateTime.now());
      if (!mounted) return;
      setState(() => _tasks.add(t));
    } catch (_) {
      _snack('Could not add task. Try again.');
    }
  }

  /// Swipe delete: UI se foran hatata hai, UNDO ka mauqa deta hai.
  /// UNDO na dabaya to snackbar band hone par backend se delete hota hai.
  void _deleteTask(StudyTask task) {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i == -1) return;
    HapticFeedback.mediumImpact();
    setState(() => _tasks.removeAt(i));
    var undone = false;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger
        .showSnackBar(SnackBar(
          content: const Text('Task deleted'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              undone = true;
              if (!mounted) return;
              setState(() => _tasks.insert(math.min(i, _tasks.length), task));
            },
          ),
        ))
        .closed
        .then((_) async {
      if (undone) return;
      try {
        await HomeService.repo.deleteTask(task.id);
      } catch (_) {
        if (!mounted) return;
        setState(() => _tasks.insert(math.min(i, _tasks.length), task));
        _snack('Could not delete task. Try again.');
      }
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Task ke time chip par tap: focus timer. "Mark done" dabane par task tick.
  Future<void> _focus(StudyTask task) async {
    final done = await showFocusTimerSheet(context, task);
    if (done == true && mounted) _toggleTask(task, true);
  }

  /// Stat card par tap: detail sheet (stats wahi hain jo Home ne load kiye).
  void _openStat(StatKind kind) {
    final d = _data;
    if (d == null) return;
    HapticFeedback.selectionClick();
    showStatSheet(context, kind, d.stats);
  }

  void _openCourseById(String id) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: id)),
    );
  }

  void _openCourse(RecommendedCourse c) => _openCourseById(c.id);

  /// Learning plan ke tile par tap: notes / quiz / project lab kholo.
  void _openPlanItem(PlanItem item) {
    HapticFeedback.selectionClick();
    final course = item.courseId;
    if (course == null) {
      // Abhi koi course shuru nahi: Courses tab par bhejo.
      widget.onTabChange(1);
      return;
    }
    Widget screen;
    switch (item.type) {
      case 'quiz':
        screen = QuizScreen(
          courseSlug: course,
          title: item.courseTitle ?? 'AI quiz',
        );
        break;
      case 'practice':
        screen = ProjectLabScreen(
          courseSlug: course,
          courseTitle: item.courseTitle ?? 'this course',
        );
        break;
      default:
        final lesson = item.lessonId;
        if (lesson == null) {
          _openCourseById(course);
          return;
        }
        screen = LessonScreen(courseId: course, lessonId: lesson);
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      if (mounted) _load(silent: true);
    });
  }

  void _push(Widget screen) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  String _greeting() {
    // Pakistan time (UTC+5), chahe phone/emulator ka time zone kuch bhi ho.
    final h = DateTime.now().toUtc().add(const Duration(hours: 5)).hour;
    if (h >= 5 && h < 12) return 'Good morning,';
    if (h >= 12 && h < 17) return 'Good afternoon,';
    if (h >= 17 && h < 21) return 'Good evening,';
    return 'Good night,';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.repo.currentUser;
    final fullName = user?.name ?? 'Learner';
    final first = fullName.trim().split(' ').first;
    final initial = first.isNotEmpty ? first[0].toUpperCase() : 'L';

    return Stack(
      children: [
        Positioned.fill(child: _page(initial, first)),
        Positioned(
          right: 18,
          bottom: 18,
          child: IgnorePointer(
            ignoring: !_showTop,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              offset: _showTop ? Offset.zero : const Offset(0, 1.6),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _showTop ? 1 : 0,
                child: Pressable(
                  onTap: _scrollToTop,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.brandGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(80),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.keyboard_arrow_up_rounded,
                        color: Colors.white, size: 30),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _page(String initial, String first) {
    return BackgroundBlobs(
      lightTop: true,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () {
            PuzzleService.refresh().then((_) {}, onError: (_) {});
            return _load(silent: true);
          },
          child: SingleChildScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _topBar(initial),
                const SizedBox(height: 22),
                Text(_greeting(),
                    style: headingStyle(
                        size: 28,
                        height: 1.2,
                        weight: FontWeight.w800,
                        letterSpacing: -0.6)),
                Row(
                  children: [
                    Flexible(
                      child: Text(first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: headingStyle(
                              size: 28,
                              height: 1.25,
                              weight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: -0.6)),
                    ),
                    const SizedBox(width: 8),
                    const WavingHand(),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Ready to take off today?',
                    style:
                        TextStyle(fontSize: 15.5, color: AppColors.textGrey)),
                const SizedBox(height: 20),
                if (_loading)
                  _skeleton()
                else if (_error != null)
                  ErrorRetry(message: _error!, onRetry: _load)
                else
                  _content(_data!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(String initial) {
    return Row(
      children: [
        const WingLogoIcon(size: 34),
        const SizedBox(width: 8),
        const WingLogoText(fontSize: 24),
        const Spacer(),
        Pressable(
          onTap: () => widget.onTabChange(2),
          scale: 0.92,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.brandGradient,
            ),
            child: Text(initial,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _skeleton() {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(child: SkeletonBox(height: 78)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 78)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 78)),
          ],
        ),
        SizedBox(height: 26),
        SkeletonBox(height: 190),
        SizedBox(height: 26),
        SkeletonBox(height: 230),
        SizedBox(height: 26),
        SkeletonBox(height: 130),
      ],
    );
  }

  Widget _content(HomeData d) {
    final s = d.stats;
    final cc = d.continueCourse;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // stats
        FadeSlideIn(
          index: 0,
          child: Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: () => _openStat(StatKind.points),
                  child: StatCard(
                    leading: const IconBubble(Icons.star_rounded),
                    value: '${s.points}',
                    countTo: s.points,
                    label: 'Points',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Pressable(
                  onTap: () => _openStat(StatKind.streak),
                  child: StatCard(
                    leading: const Pulse(
                      child:
                          IconBubble(Icons.local_fire_department_rounded),
                    ),
                    value: '${s.streak}',
                    countTo: s.streak,
                    label: 'Day Streak',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Pressable(
                  onTap: () => _openStat(StatKind.progress),
                  child: StatCard(
                    leading: ProgressRing(value: s.progress, size: 38),
                    value: '${(s.progress * 100).round()}%',
                    countTo: (s.progress * 100).round(),
                    suffix: '%',
                    label: 'Progress',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // meri rank (sab students mein)
        const FadeSlideIn(index: 1, child: RankHomeCard()),
        const SizedBox(height: 18),

        // time travel learning
        const FadeSlideIn(index: 1, child: TimeTravelHomeCard()),
        const SizedBox(height: 18),

        // daily puzzle (sab ke liye roz ek)
        const FadeSlideIn(index: 1, child: PuzzleHomeCard()),
        const SizedBox(height: 26),

        // unique features
        ExploreGrid(
          onSimulation: () => _push(const SimulationScreen()),
          onReverse: () {
            if (cc == null) {
              _snack('Start a course first, then teach it to the AI.');
              widget.onTabChange(1);
            } else {
              _push(LabChatScreen(slug: cc.id, mode: labModes['reverse']!));
            }
          },
          onProjects: () {
            if (cc == null) {
              widget.onTabChange(1);
            } else {
              _push(ProjectLabScreen(courseSlug: cc.id, courseTitle: cc.title));
            }
          },
          onBadges: () => _push(const AchievementsScreen()),
        ),
        const SizedBox(height: 26),

        // continue learning
        if (cc != null) ...[
          FadeSlideIn(
            index: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle('Continue learning',
                    action: 'View all', onAction: () => widget.onTabChange(1)),
                const SizedBox(height: 12),
                ContinueCard(
                  course: cc,
                  onContinue: () => _openCourseById(cc.id),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
        ],

        // study planner
        FadeSlideIn(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Study planner'),
              const SizedBox(height: 12),
              StudyPlannerCard(
                tasks: _tasks,
                onToggle: _toggleTask,
                onAdd: _addTask,
                onDelete: _deleteTask,
                onFocus: _focus,
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),

        // AI assistant
        FadeSlideIn(
          index: 3,
          child: AiAssistantCard(onAsk: (q) => showAiChatSheet(context, q)),
        ),
        const SizedBox(height: 26),

        // learning plan
        if (d.plan.isNotEmpty) ...[
          FadeSlideIn(
            index: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Your learning plan'),
                const SizedBox(height: 12),
                for (int i = 0; i < d.plan.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  PlanTile(
                    item: d.plan[i],
                    onTap: () => _openPlanItem(d.plan[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 26),
        ],

        const FactCard(),
        const SizedBox(height: 26),

        // recommended
        if (d.recommended.isNotEmpty)
          FadeSlideIn(
            index: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Recommended for you'),
                const SizedBox(height: 12),
                RecommendedCarousel(
                  items: d.recommended,
                  onTap: _openCourse,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
