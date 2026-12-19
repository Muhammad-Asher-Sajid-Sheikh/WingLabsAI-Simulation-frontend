import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/voice_input.dart';
import '../../core/widgets/background_blobs.dart';
import '../home/data/home_service.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import 'achievements_screen.dart';
import 'course_detail_screen.dart';
import 'data/courses_service.dart';
import 'models/course_models.dart';
import 'widgets/course_card.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/schedule_sheet.dart';

/// Dashboard ka Courses tab.
/// Data CoursesService.repo se aata hai (abhi dummy). Backend lagane par is
/// file ko haath lagane ki zaroorat nahi.
///
/// Search / category / level / sort abhi app mein local hote hain, isliye
/// backend ko sirf GET /courses dena hai.
class CoursesTab extends StatefulWidget {
  const CoursesTab({super.key});

  @override
  State<CoursesTab> createState() => _CoursesTabState();
}

class _CoursesTabState extends State<CoursesTab> {
  static const String _all = 'All';
  static const String _saved = 'Saved';

  List<Course> _courses = [];
  String? _error;
  bool _loading = true;

  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _category = _all;
  CourseFilter _filter = const CourseFilter();

  @override
  void initState() {
    super.initState();
    CoursesService.changes.addListener(_onExternalChange);
    _load();
  }

  @override
  void dispose() {
    CoursesService.changes.removeListener(_onExternalChange);
    _search.dispose();
    super.dispose();
  }

  void _onExternalChange() {
    if (mounted) _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await CoursesService.repo.getCourses();
      if (!mounted) return;
      setState(() {
        _courses = list;
        _loading = false;
        _error = null;
      });
    } on CoursesException catch (e) {
      _fail(e.message, silent);
    } catch (_) {
      _fail('Could not load courses. Check your internet and try again.', silent);
    }
  }

  void _fail(String msg, bool silent) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      // purana data dikh raha ho to error se usko mat hatao
      if (!silent || _courses.isEmpty) _error = msg;
    });
  }

  // ---------------- derived data ----------------

  List<String> get _categories {
    final set = <String>[];
    for (final c in _courses) {
      if (!set.contains(c.category)) set.add(c.category);
    }
    return set;
  }

  bool get _filtering =>
      _query.trim().isNotEmpty || _category != _all || _filter.level != null;

  List<Course> get _visible {
    final q = _query.trim().toLowerCase();
    final list = _courses.where((c) {
      if (_category == _saved && !c.isBookmarked) return false;
      if (_category != _all && _category != _saved && c.category != _category) {
        return false;
      }
      if (_filter.level != null && c.level != _filter.level) return false;
      if (q.isNotEmpty) {
        final hay = '${c.title} ${c.description} ${c.category}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (_filter.sort) {
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'shortest':
        list.sort((a, b) => a.durationMin.compareTo(b.durationMin));
        break;
      default:
        list.sort((a, b) => b.ratingCount.compareTo(a.ratingCount));
    }
    return list;
  }

  List<Course> get _myLearning =>
      _courses.where((c) => c.isEnrolled && c.progress < 1).toList()
        ..sort((a, b) => b.progress.compareTo(a.progress));

  // ---------------- actions ----------------

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openCourse(Course c) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: c.id)),
    );
  }

  void _openAchievements() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AchievementsScreen()),
    );
  }

  /// Bookmark: UI foran badalta hai, fail ho to wapas.
  Future<void> _toggleBookmark(Course c) async {
    final i = _courses.indexWhere((x) => x.id == c.id);
    if (i == -1) return;
    HapticFeedback.selectionClick();
    final next = !c.isBookmarked;
    setState(() => _courses[i] = c.copyWith(isBookmarked: next));
    try {
      await CoursesService.repo.setBookmark(c.id, next);
      CoursesService.notifyChanged();
    } catch (_) {
      if (!mounted) return;
      setState(() => _courses[i] = c);
      _snack('Could not update bookmark. Try again.');
    }
  }

  /// "My learning" card ka calendar button: course ko study planner mein daalo.
  /// Lessons detail se aate hain, isliye pehle detail load karte hain.
  Future<void> _planCourse(Course c) async {
    HapticFeedback.selectionClick();
    Course full = c;
    try {
      full = await CoursesService.repo.getCourseDetail(c.id);
    } catch (_) {
      // detail na mile to bhi single session plan ho sakta hai
    }
    if (!mounted) return;
    final upcoming = full.allLessons.where((l) => !l.done).toList();
    final slots =
        await showScheduleSheet(context, course: full, upcoming: upcoming);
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

  Future<void> _openFilter() async {
    final f = await showFilterSheet(context, _filter);
    if (f != null && mounted) setState(() => _filter = f);
  }

  void _clearFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _category = _all;
      _filter = const CourseFilter();
    });
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    return BackgroundBlobs(
      lightTop: true,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _load(silent: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              _header(),
              const SizedBox(height: 18),
              _searchRow(),
              const SizedBox(height: 14),
              _categoryChips(),
              const SizedBox(height: 20),
              if (_loading)
                _skeleton()
              else if (_error != null)
                ErrorRetry(message: _error!, onRetry: _load)
              else
                ..._content(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course Library',
                  style: headingStyle(
                      size: 28,
                      weight: FontWeight.w800,
                      letterSpacing: -0.6,
                      height: 1.2)),
              const SizedBox(height: 4),
              Text('Aerodynamics & aerospace, curated for you.',
                  style: TextStyle(fontSize: 14.5, color: AppColors.textGrey)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Pressable(
          onTap: _openAchievements,
          scale: 0.92,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.softBlue, width: 1.2),
            ),
            child: const Icon(Icons.emoji_events_rounded,
                color: AppColors.primary, size: 24),
          ),
        ),
      ],
    );
  }

  Widget _searchRow() {
    final active = _filter.activeCount;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: AppColors.softBlue, width: 1.2),
            ),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: AppColors.navy, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search courses...',
                hintStyle: TextStyle(color: AppColors.textGrey),
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.textGrey),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_query.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: AppColors.textGrey),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                    VoiceMicButton(
                      controller: _search,
                      onChanged: () {
                        if (mounted) setState(() => _query = _search.text);
                      },
                    ),
                  ],
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Pressable(
          onTap: _openFilter,
          scale: 0.92,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active > 0 ? AppColors.primary : AppColors.surface,
                  border: Border.all(
                      color: active > 0 ? AppColors.primary : AppColors.softBlue,
                      width: 1.2),
                ),
                child: Icon(Icons.tune_rounded,
                    color: active > 0 ? Colors.white : AppColors.primary),
              ),
              if (active > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      shape: BoxShape.circle,
                    ),
                    child: Text('$active',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.background)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryChips() {
    final items = <String>[_all, _saved, ..._categories];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final label = items[i];
          final selected = label == _category;
          return Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _category = label);
            },
            scale: 0.95,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.softBlue2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (label == _saved) ...[
                    Icon(Icons.bookmark_rounded,
                        size: 16,
                        color: selected ? Colors.white : AppColors.primary),
                    const SizedBox(width: 5),
                  ],
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.primary)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _skeleton() {
    return const Column(
      children: [
        SkeletonBox(height: 60, radius: 18),
        SizedBox(height: 22),
        SkeletonBox(height: 128),
        SizedBox(height: 14),
        SkeletonBox(height: 128),
        SizedBox(height: 14),
        SkeletonBox(height: 128),
        SizedBox(height: 14),
        SkeletonBox(height: 128),
      ],
    );
  }

  List<Widget> _content() {
    final list = _visible;
    final mine = _myLearning;
    final widgets = <Widget>[];

    if (!_filtering) {
      // achievements banner
      widgets.add(FadeSlideIn(index: 0, child: _achievementsBanner()));
      widgets.add(const SizedBox(height: 24));

      // my learning
      if (mine.isNotEmpty) {
        widgets.add(FadeSlideIn(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('My learning (${mine.length})'),
              const SizedBox(height: 12),
              SizedBox(
                height: 190,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: mine.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => Pressable(
                    onTap: () => _openCourse(mine[i]),
                    scale: 0.98,
                    child: MyLearningCard(
                      course: mine[i],
                      onContinue: () => _openCourse(mine[i]),
                      onPlan: () => _planCourse(mine[i]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ));
        widgets.add(const SizedBox(height: 26));
      }
    }

    widgets.add(SectionTitle(
        _filtering ? '${list.length} result${list.length == 1 ? '' : 's'}' : 'All courses (${list.length})',
        action: _filtering ? 'Clear' : null,
        onAction: _clearFilters));
    widgets.add(const SizedBox(height: 12));

    if (list.isEmpty) {
      widgets.add(_empty());
    } else {
      for (int i = 0; i < list.length; i++) {
        if (i > 0) widgets.add(const SizedBox(height: 12));
        widgets.add(FadeSlideIn(
          index: i < 6 ? i : 6,
          child: CourseCard(
            course: list[i],
            onTap: () => _openCourse(list[i]),
            onBookmark: () => _toggleBookmark(list[i]),
          ),
        ));
      }
    }
    return widgets;
  }

  Widget _achievementsBanner() {
    return Pressable(
      onTap: _openAchievements,
      scale: 0.985,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withAlpha(60),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  color: Color(0x33FFFFFF), shape: BoxShape.circle),
              child: const Icon(Icons.emoji_events_rounded,
                  color: Colors.white, size: 26),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your achievements',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 2),
                  Text('Level, streak, weekly activity & badges',
                      style: TextStyle(color: Color(0xDDFFFFFF), fontSize: 12.5)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _empty() {
    final savedOnly = _category == _saved && _query.trim().isEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: cardDeco(),
      child: Column(
        children: [
          Icon(savedOnly ? Icons.bookmark_border_rounded : Icons.search_off_rounded,
              size: 42, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(savedOnly ? 'No saved courses yet' : 'No courses found',
              style: headingStyle(size: 17)),
          const SizedBox(height: 4),
          Text(
              savedOnly
                  ? 'Tap the bookmark on any course to save it here.'
                  : 'Try a different word or clear the filters.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textGrey)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _clearFilters,
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }
}
