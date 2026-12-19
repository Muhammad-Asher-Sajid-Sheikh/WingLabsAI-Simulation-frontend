import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/simple_markdown.dart';
import '../certificates/certificate_screen.dart';
import '../quiz/quiz_screen.dart';
import 'data/courses_service.dart';
import 'widgets/ai_tools_sheet.dart';
import 'widgets/listen_card.dart';
import 'models/course_models.dart';

/// Lesson player: backend se `GET /courses/pages/{id}` ka Markdown dikhata hai.
/// Previous / Next, "Mark as read" (+2 points pehli baar) aur lesson ka quiz.
class LessonScreen extends StatefulWidget {
  /// Course ka slug (CourseDetailScreen.courseId wala).
  final String courseId;

  /// Lesson (page) ki id.
  final String lessonId;

  const LessonScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late String _pageId = widget.lessonId;
  Map<String, dynamic>? _page;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  final ScrollController _scroll = ScrollController();
  final LessonSpeaker _speaker = LessonSpeaker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _speaker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _selected = '';

  Future<void> _load() async {
    _selected = '';
    _speaker.stop();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.instance.get('/courses/pages/$_pageId');
      if (!mounted) return;
      setState(() {
        _page = r as Map<String, dynamic>;
        _loading = false;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load this lesson. Please try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = msg;
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _goTo(Object? pageId) {
    if (pageId == null) return;
    _pageId = '$pageId';
    _load();
  }

  Future<void> _markRead({required bool thenNext}) async {
    final p = _page;
    if (p == null || _busy) return;
    final wasRead = p['is_read'] == true;
    final next = p['next_page_id'];
    setState(() => _busy = true);
    try {
      final updated =
          await CoursesService.repo.setLessonDone(widget.courseId, _pageId, true);
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() {
        _page = {...p, 'is_read': true};
        _busy = false;
      });
      _snack(wasRead ? 'Marked as read' : 'Marked as read  +2 points');
      if (updated.completed && !wasRead) {
        final go = await _courseCompleteDialog();
        if (!mounted) return;
        if (go == true) {
          await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => CertificateScreen(
              courseSlug: widget.courseId,
              courseTitle: updated.title,
            ),
          ));
          return;
        }
      }
      if (thenNext && next != null) {
        _goTo(next);
      } else if (thenNext && next == null) {
        Navigator.of(context).maybePop();
      }
    } on CoursesException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Could not save your progress. Try again.');
    }
  }

  Future<bool?> _courseCompleteDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Course complete! 🎉',
            style: TextStyle(
                color: AppColors.navy, fontWeight: FontWeight.w800)),
        content: Text(
          'You finished every lesson. Your certificate is ready.',
          style: TextStyle(color: AppColors.textGrey, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Get certificate'),
          ),
        ],
      ),
    );
  }

  void _openQuiz() {
    final p = _page;
    if (p == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        courseSlug: widget.courseId,
        pageId: int.tryParse(_pageId),
        title: (p['title'] as String?) ?? 'Quiz',
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = _page;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        child: SafeArea(
          child: Column(
            children: [
              _topBar(p),
              Expanded(child: _body(p)),
              if (p != null && _error == null) _bottomBar(p),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(Map<String, dynamic>? p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              p == null ? 'Lesson' : ((p['course_title'] as String?) ?? 'Lesson'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          if (p != null && p['is_read'] == true)
            const Icon(Icons.check_circle_rounded,
                color: AppColors.primaryLight, size: 24),
        ],
      ),
    );
  }

  Widget _body(Map<String, dynamic>? p) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || p == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(_error ?? 'Lesson not found.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textGrey, fontSize: 15)),
              const SizedBox(height: 16),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    final module = (p['module_title'] as String?) ?? '';
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (module.isNotEmpty)
            Text(
              module.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryLight,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            (p['title'] as String?) ?? '',
            style: TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 14),
          ListenCard(
            speaker: _speaker,
            title: (p['title'] as String?) ?? '',
            markdown: (p['content_md'] as String?) ?? '',
          ),
          SelectionArea(
            onSelectionChanged: (s) {
              final t = s?.plainText.trim() ?? '';
              if (t.length >= 3) _selected = t;
            },
            child: SimpleMarkdown((p['content_md'] as String?) ?? ''),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => showAiTools(
              context,
              text: _selected.isNotEmpty
                  ? _selected
                  : (p['content_md'] as String?) ?? '',
              pageId: int.tryParse(_pageId),
            ),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('AI help (text select karein ya poora lesson)'),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _openQuiz,
            icon: const Icon(Icons.quiz_rounded),
            label: const Text('Quiz me on this lesson'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
              side: const BorderSide(color: AppColors.primaryLight),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(Map<String, dynamic> p) {
    final prev = p['prev_page_id'];
    final next = p['next_page_id'];
    final read = p['is_read'] == true;
    final label = next != null
        ? (read ? 'Next lesson' : 'Mark as read & next')
        : (read ? 'Finish' : 'Mark as read');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.softBlue)),
      ),
      child: Row(
        children: [
          if (prev != null) ...[
            Container(
              height: 60,
              width: 60,
              decoration: BoxDecoration(
                color: AppColors.softBlue2,
                borderRadius: BorderRadius.circular(30),
              ),
              child: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                onPressed: _busy ? null : () => _goTo(prev),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: PrimaryButton(
              text: label,
              loading: _busy,
              icon: next != null
                  ? Icons.arrow_forward_rounded
                  : Icons.check_rounded,
              onPressed: () {
                if (read) {
                  if (next != null) {
                    _goTo(next);
                  } else {
                    Navigator.of(context).maybePop();
                  }
                } else {
                  _markRead(thenNext: true);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
