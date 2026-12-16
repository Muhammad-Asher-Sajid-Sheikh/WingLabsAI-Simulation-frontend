import 'package:flutter/material.dart';
import '../quiz/quiz_screen.dart';
import 'study_lab_screen.dart';
import '../projects/project_lab_screen.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/primary_button.dart';
import '../home/data/home_service.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_effects.dart';
import '../home/widgets/home_interactive.dart';
import 'data/courses_service.dart';
import '../certificates/certificate_screen.dart';
import 'lesson_screen.dart';
import 'study_lab/lab_widgets.dart' show PressScale;
import 'models/course_models.dart';
import 'widgets/course_card.dart';
import 'widgets/schedule_sheet.dart';

/// Ek course ka poora page: overview, curriculum, enroll, bookmark,
/// lessons tick aur Study Planner mein add karna.
class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Course? _course;
  String? _error;
  bool _loading = true;
  bool _busy = false; // enroll chal raha hai
  int _tab = 0; // 0 = Overview, 1 = Curriculum
  final Set<String> _open = {}; // khule hue chapters

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final c = await CoursesService.repo.getCourseDetail(widget.courseId);
      if (!mounted) return;
      setState(() {
        _course = c;
        _loading = false;
        _openNextChapter(c);
      });
    } on CoursesException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load this course. Check your internet and try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = msg;
    });
  }

  /// Pehla adhoora chapter khol do (ya pehla chapter).
  void _openNextChapter(Course c) {
    if (c.chapters.isEmpty) return;
    CourseChapter target = c.chapters.first;
    for (final ch in c.chapters) {
      if (ch.doneCount < ch.lessons.length) {
        target = ch;
        break;
      }
    }
    _open.add(target.id);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------------- actions ----------------

  Future<void> _toggleBookmark() async {
    final c = _course;
    if (c == null) return;
    HapticFeedback.selectionClick();
    final next = !c.isBookmarked;
    setState(() => _course = c.copyWith(isBookmarked: next));
    try {
      await CoursesService.repo.setBookmark(c.id, next);
      CoursesService.notifyChanged();
      _snack(next ? 'Saved to bookmarks' : 'Removed from bookmarks');
    } catch (_) {
      if (!mounted) return;
      setState(() => _course = c);
      _snack('Could not update bookmark. Try again.');
    }
  }

  Future<void> _enroll() async {
    final c = _course;
    if (c == null || _busy) return;
    HapticFeedback.lightImpact();
    setState(() => _busy = true);
    try {
      final updated = await CoursesService.repo.enroll(c.id);
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() {
        _course = updated;
        _busy = false;
        _openNextChapter(updated);
        _tab = 1;
      });
      _snack('You are enrolled. Happy learning!');
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Could not enroll. Try again.');
    }
  }

  /// Lesson tick: UI foran badalta hai, backend ko batata hai, fail ho to wapas.
  Future<void> _toggleLesson(CourseLesson l) async {
    final c = _course;
    if (c == null) return;
    if (!c.isEnrolled) {
      _snack('Enroll first to track your progress.');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _course = c.withLessonDone(l.id, !l.done));
    try {
      final updated =
          await CoursesService.repo.setLessonDone(c.id, l.id, !l.done);
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() => _course = updated);
    } catch (_) {
      if (!mounted) return;
      setState(() => _course = c);
      _snack('Could not update lesson. Try again.');
    }
  }

  /// Course ya ek lesson ko Study Planner mein daalo.
  Future<void> _plan({CourseLesson? lesson}) async {
    final c = _course;
    if (c == null) return;
    HapticFeedback.selectionClick();
    final upcoming = c.allLessons.where((l) => !l.done).toList();
    final slots = await showScheduleSheet(
      context,
      course: c,
      lesson: lesson,
      upcoming: upcoming,
    );
    if (slots == null || !mounted) return;
    try {
      for (final s in slots) {
        await HomeService.repo.addTask(s.input, s.date);
      }
      HomeService.notifyChanged();
      _snack(slots.length == 1
          ? 'Added to your Study Planner'
          : 'Added ${slots.length} tasks to your Study Planner');
    } catch (_) {
      _snack('Could not add to planner. Try again.');
    }
  }

  /// "Continue learning": agla adhoora lesson dikhao (player abhi baaki hai).
  void _continue() {
    final c = _course;
    if (c == null) return;
    CourseLesson? next;
    for (final l in c.allLessons) {
      if (!l.done) {
        next = l;
        break;
      }
    }
    if (next == null) {
      _snack('You have finished every lesson. Great work!');
      return;
    }
    final target = next;
    setState(() {
      _tab = 1;
      for (final ch in c.chapters) {
        if (ch.lessons.any((l) => l.id == target.id)) _open.add(ch.id);
      }
    });
    _openLesson(target);
  }

  void _openCertificate() {
    final c = _course;
    if (c == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          CertificateScreen(courseSlug: widget.courseId, courseTitle: c.title),
    ));
  }

  /// Lesson player kholo; wapas aane par progress dobara load karo.
  Future<void> _openLesson(CourseLesson l) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LessonScreen(courseId: widget.courseId, lessonId: l.id),
    ));
    if (!mounted) return;
    try {
      final c = await CoursesService.repo.getCourseDetail(widget.courseId);
      if (mounted) setState(() => _course = c);
    } catch (_) {}
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final c = _course;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        lightTop: true,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _topBar(c),
              Expanded(
                child: _loading
                    ? _skeleton()
                    : (_error != null || c == null)
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: ErrorRetry(
                                message: _error ?? 'Something went wrong.',
                                onRetry: _load),
                          )
                        : _body(c),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: (c == null || _loading) ? null : _bottomBar(c),
    );
  }

  Widget _topBar(Course? c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          _circleButton(Icons.arrow_back_rounded,
              () => Navigator.of(context).maybePop()),
          const Spacer(),
          if (c != null)
            _circleButton(
              c.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              _toggleBookmark,
              active: c.isBookmarked,
            ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap,
      {bool active = false}) {
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(color: AppColors.softBlue, width: 1.2),
        ),
        child: Icon(icon,
            size: 22, color: active ? AppColors.primary : AppColors.navy),
      ),
    );
  }

  Widget _skeleton() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        children: [
          SkeletonBox(height: 130),
          SizedBox(height: 14),
          SkeletonBox(height: 44, radius: 22),
          SizedBox(height: 14),
          SkeletonBox(height: 90),
          SizedBox(height: 14),
          SkeletonBox(height: 160),
        ],
      ),
    );
  }

  Widget _body(Course c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _header(c),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _metaChip(Icons.schedule_rounded, c.durationLabel),
            _metaChip(Icons.play_circle_outline_rounded,
                '${c.lessonCount} lessons'),
            if (c.ratingCount > 0)
              _metaChip(Icons.star_rounded,
                  '${c.rating} (${_compact(c.ratingCount)})'),
          ],
        ),
        if (c.isEnrolled) ...[
          const SizedBox(height: 14),
          _progressCard(c),
        ],
        const SizedBox(height: 18),
        _tabs(),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _tab == 0
              ? KeyedSubtree(key: const ValueKey('ov'), child: _overview(c))
              : KeyedSubtree(key: const ValueKey('cu'), child: _curriculum(c)),
        ),
      ],
    );
  }

  /// "Dr. Ayesha Malik" => "A"
  String _initial(String name) {
    var n = name.trim();
    for (final p in const ['Dr. ', 'Eng. ', 'Capt. ', 'Prof. ']) {
      if (n.startsWith(p)) n = n.substring(p.length);
    }
    return n.isEmpty ? '?' : n.substring(0, 1).toUpperCase();
  }

  String _compact(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(n >= 10000 ? 0 : 1)}k' : '$n';

  Widget _header(Course c) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: AppColors.softBlue2,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Floating(
            dy: 3,
            child: Icon(iconForKey(c.iconKey),
                size: 48, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LevelPill(c.level),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(c.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.textGrey)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(c.title,
                  style: headingStyle(size: 21, height: 1.2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy)),
        ],
      ),
    );
  }

  Widget _progressCard(Course c) {
    final all = c.allLessons;
    final done = all.where((l) => l.done).length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Your progress',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.navy)),
              const Spacer(),
              Text('${(c.progress * 100).round()}%',
                  style: headingStyle(size: 16)),
            ],
          ),
          const SizedBox(height: 6),
          PlaneProgressBar(value: c.progress, barHeight: 7),
          const SizedBox(height: 4),
          Text('$done of ${all.length} lessons completed',
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget seg(String label, int i) {
      final sel = _tab == i;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _tab = i);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: sel ? Colors.white : AppColors.textGrey)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(children: [seg('Overview', 0), seg('Curriculum', 1)]),
    );
  }

  // ---------------- overview ----------------

  /// Bada gradient card: AI Study Lab ka darwaza.
  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.softBlue, width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.softBlue2,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: AppColors.primaryLight, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textGrey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _studyLabBanner(Course c) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              StudyLabScreen(courseSlug: widget.courseId, courseTitle: c.title),
        ));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2B7BFF), Color(0xFF6A4DFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B7BFF).withAlpha(80),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(46),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI Study Lab',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  SizedBox(height: 3),
                  Text('Tutor, flashcards, concept maps, case studies & more',
                      style: TextStyle(
                          fontSize: 13, height: 1.3, color: Colors.white70)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _overview(Course c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About this course', style: headingStyle(size: 18)),
        const SizedBox(height: 8),
        Text(c.description,
            style: TextStyle(
                fontSize: 15, height: 1.5, color: AppColors.textGrey)),
        const SizedBox(height: 14),
        _studyLabBanner(c),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _actionTile(
                icon: Icons.quiz_rounded,
                title: 'Course quiz',
                subtitle: 'Test yourself',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      QuizScreen(courseSlug: widget.courseId, title: c.title),
                )),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionTile(
                icon: Icons.science_rounded,
                title: 'Project lab',
                subtitle: 'Build & get review',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ProjectLabScreen(
                      courseSlug: widget.courseId, courseTitle: c.title),
                )),
              ),
            ),
          ],
        ),
        if (c.whatYouLearn.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: cardDeco(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.track_changes_rounded,
                        color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text("What you'll learn", style: headingStyle(size: 16)),
                  ],
                ),
                const SizedBox(height: 10),
                for (final t in c.whatYouLearn)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.check_circle_rounded,
                              size: 18, color: AppColors.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(t,
                              style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.35,
                                  color: AppColors.navy)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (c.instructorName.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: cardDeco(),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.brandGradient,
                  ),
                  child: Text(_initial(c.instructorName),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Instructor',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textGrey)),
                      Text(c.instructorName,
                          style: headingStyle(size: 15.5)),
                      Text(c.instructorTitle,
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textGrey)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _plannerPromo(c),
      ],
    );
  }

  Widget _plannerPromo(Course c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded,
              color: Colors.white, size: 34),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Plan your learning',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                SizedBox(height: 2),
                Text('Add study sessions to your planner.',
                    style:
                        TextStyle(color: Color(0xDDFFFFFF), fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pressable(
            onTap: () => _plan(),
            scale: 0.94,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Add',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- curriculum ----------------

  Widget _curriculum(Course c) {
    final allOpen = c.chapters.isNotEmpty &&
        c.chapters.every((ch) => _open.contains(ch.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Chapters (${c.lessonCount} lessons)',
                  style: headingStyle(size: 18)),
            ),
            GestureDetector(
              onTap: () => setState(() {
                if (allOpen) {
                  _open.clear();
                } else {
                  _open.addAll(c.chapters.map((e) => e.id));
                }
              }),
              child: Text(allOpen ? 'Collapse all' : 'Expand all',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (c.chapters.isEmpty)
          Text('Curriculum will appear here soon.',
              style: TextStyle(color: AppColors.textGrey))
        else
          for (int i = 0; i < c.chapters.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            FadeSlideIn(index: i, child: _chapterCard(c.chapters[i], i + 1)),
          ],
      ],
    );
  }

  Widget _chapterCard(CourseChapter ch, int number) {
    final open = _open.contains(ch.id);
    return Container(
      decoration: cardDeco(),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (open) {
                  _open.remove(ch.id);
                } else {
                  _open.add(ch.id);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.softBlue2,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('$number',
                        style: headingStyle(size: 16, color: AppColors.primary)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ch.title,
                            style: headingStyle(size: 15, height: 1.25)),
                        const SizedBox(height: 2),
                        Text(
                            '${ch.lessons.length} lessons • ${ch.durationMin} min • ${ch.doneCount}/${ch.lessons.length} done',
                            style: TextStyle(
                                fontSize: 12.5, color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Column(
                    children: [
                      Divider(height: 1, color: AppColors.softBlue),
                      for (final l in ch.lessons) _lessonRow(l),
                      const SizedBox(height: 4),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'notes':
        return Icons.description_outlined;
      case 'quiz':
        return Icons.checklist_rounded;
      case 'code':
        return Icons.code_rounded;
      default:
        return Icons.play_circle_outline_rounded;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'notes':
        return 'Notes';
      case 'quiz':
        return 'Quiz';
      case 'code':
        return 'Code practice';
      default:
        return 'Video';
    }
  }

  Widget _lessonRow(CourseLesson l) {
    return InkWell(
      onTap: () => _openLesson(l),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggleLesson(l),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  l.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 26,
                  color: l.done ? AppColors.primary : AppColors.textGrey,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.title,
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(_typeIcon(l.type),
                          size: 14, color: AppColors.textGrey),
                      const SizedBox(width: 4),
                      Text('${_typeLabel(l.type)} • ${l.durationMin} min',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textGrey)),
                    ],
                  ),
                ],
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _plan(lesson: l),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.event_available_rounded,
                    size: 22, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- bottom bar ----------------

  Widget _bottomBar(Course c) {
    final label = !c.isEnrolled
        ? 'Enroll now'
        : (c.completed ? 'Get certificate' : 'Continue learning');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Pressable(
                onTap: () => _plan(),
                scale: 0.92,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue2,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.event_available_rounded,
                      color: AppColors.primary, size: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  text: label,
                  icon: c.completed
                      ? Icons.workspace_premium_rounded
                      : (c.isEnrolled
                          ? Icons.arrow_forward_rounded
                          : Icons.play_arrow_rounded),
                  loading: _busy,
                  onPressed: !c.isEnrolled
                      ? _enroll
                      : (c.completed ? _openCertificate : _continue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
