import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/primary_button.dart';
import '../courses/data/courses_service.dart';
import '../courses/study_lab/lab_widgets.dart' show FadeSlideIn, PressScale;

const _green = Color(0xFF1FA971);
const _red = Color(0xFFE5484D);
const _amber = Color(0xFFF59E0B);

/// AI quiz: POST /quiz/start -> sawal ek ek karke -> POST /quiz/{id}/submit.
/// [pageId] de to quiz sirf us lesson par hota hai, warna poore course par.
class QuizScreen extends StatefulWidget {
  final String courseSlug;
  final int? pageId;
  final String title;

  const QuizScreen({
    super.key,
    required this.courseSlug,
    this.pageId,
    this.title = 'AI quiz',
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  int? _attemptId;
  List<Map<String, dynamic>> _questions = [];
  final Map<int, int> _answers = {}; // question id -> selected index
  int _index = 0;
  bool _forward = true; // next ya back (animation ki direction)
  Map<String, dynamic>? _result;
  bool _onlyWrong = false;
  final Set<int> _open = {}; // review cards jo khule hain

  @override
  void initState() {
    super.initState();
    _start();
  }

  int _qid(Map<String, dynamic> q) => (q['id'] as num).toInt();

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _answers.clear();
      _open.clear();
      _onlyWrong = false;
      _index = 0;
      _forward = true;
    });
    try {
      final r = await ApiClient.instance.post(
        '/quiz/start',
        body: {
          'course_slug': widget.courseSlug,
          if (widget.pageId != null) 'page_id': widget.pageId,
        },
        timeout: ApiConfig.aiTimeout,
      ) as Map<String, dynamic>;
      final qs = ((r['questions'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      if (qs.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'No questions are available for this yet.';
        });
        return;
      }
      setState(() {
        _attemptId = (r['attempt_id'] as num).toInt();
        _questions = qs;
        _loading = false;
      });
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not start the quiz. Please try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _submitting = false;
      _error = msg;
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    if (_submitting || _attemptId == null) return;
    setState(() => _submitting = true);
    try {
      final r = await ApiClient.instance.post(
        '/quiz/$_attemptId/submit',
        body: {
          'answers': [
            for (final q in _questions)
              if (_answers.containsKey(_qid(q)))
                {
                  'question_id': _qid(q),
                  'selected_index': _answers[_qid(q)],
                },
          ],
        },
        timeout: ApiConfig.aiTimeout,
      ) as Map<String, dynamic>;
      CoursesService.notifyChanged(); // points / achievements refresh
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _result = r;
        _submitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('Could not submit. Try again.');
    }
  }

  void _go(int to) {
    if (to < 0 || to >= _questions.length || to == _index) return;
    setState(() {
      _forward = to > _index;
      _index = to;
    });
  }

  void _pick(int qid, int i) {
    HapticFeedback.selectionClick();
    setState(() => _answers[qid] = i);
  }

  Future<bool> _confirmLeave() async {
    if (_result != null || _answers.isEmpty || _loading || _error != null) {
      return true;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Leave this quiz?',
            style: TextStyle(
                color: AppColors.navy, fontWeight: FontWeight.w800)),
        content: Text('Your ${_answers.length} answers will be lost.',
            style: TextStyle(color: AppColors.textGrey)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep going')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Leave', style: TextStyle(color: _red))),
        ],
      ),
    );
    return leave == true;
  }

  Future<void> _close() async {
    final nav = Navigator.of(context);
    if (await _confirmLeave()) nav.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final guard = _result == null && _answers.isNotEmpty;
    return PopScope(
      canPop: !guard,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BackgroundBlobs(
          child: SafeArea(
            child: Column(
              children: [
                _topBar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    layoutBuilder: _topLayout,
                    child: KeyedSubtree(
                      key: ValueKey(
                          '${_loading}_${_error != null}_${_result != null}'),
                      child: _content(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _topLayout(Widget? current, List<Widget> previous) {
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.topCenter,
      children: [...previous, if (current != null) current],
    );
  }

  Widget _topBar() {
    final showCount = !_loading && _error == null && _result == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.close_rounded, color: AppColors.navy),
            onPressed: _close,
          ),
          Expanded(
            child: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          if (showCount)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softBlue2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_answers.length}/${_questions.length} answered',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryLight,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _content() {
    if (_loading) return const _QuizLoading();
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 52, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textGrey, fontSize: 15, height: 1.4)),
              const SizedBox(height: 18),
              SizedBox(
                width: 180,
                child: PrimaryButton(
                  text: 'Try again',
                  icon: Icons.refresh_rounded,
                  onPressed: _start,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_result != null) return _resultView(_result!);
    return _questionView();
  }

  // ---------------- question ----------------

  Widget _progressDots() {
    return SizedBox(
      height: 10,
      child: Row(
        children: [
          for (int i = 0; i < _questions.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => _go(i),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: i == _index
                          ? AppColors.primaryLight
                          : (_answers.containsKey(_qid(_questions[i]))
                              ? AppColors.primaryLight.withAlpha(110)
                              : AppColors.softBlue),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _questionView() {
    final q = _questions[_index];
    final qid = _qid(q);
    final options = ((q['options'] as List?) ?? []).map((e) => '$e').toList();
    final selected = _answers[qid];
    final last = _index == _questions.length - 1;
    final answeredAll = _answers.length == _questions.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question ${_index + 1} of ${_questions.length}',
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _progressDots(),
              const SizedBox(height: 10),
              _levelMeter((q['difficulty'] as num?)?.toInt() ?? 1),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            layoutBuilder: _topLayout,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              final incoming = child.key == ValueKey<int>(_index);
              final from = incoming
                  ? Offset(_forward ? 0.25 : -0.25, 0)
                  : Offset(_forward ? -0.25 : 0.25, 0);
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: from, end: Offset.zero)
                      .animate(anim),
                  child: child,
                ),
              );
            },
            child: SingleChildScrollView(
              key: ValueKey<int>(_index),
              primary: false,
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.softBlue),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      (q['question_text'] as String?) ?? '',
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.45,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (int i = 0; i < options.length; i++)
                    FadeSlideIn(
                      key: ValueKey('q${qid}_o$i'),
                      index: i,
                      child: _option(i, options[i], selected == i, qid),
                    ),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.softBlue)),
          ),
          child: Row(
            children: [
              if (_index > 0) ...[
                Container(
                  height: 60,
                  width: 60,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue2,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                    onPressed: () => _go(_index - 1),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: PrimaryButton(
                  text: last ? 'Submit' : 'Next',
                  icon: last ? Icons.check_rounded : Icons.arrow_forward_rounded,
                  loading: _submitting,
                  onPressed: () {
                    if (!last) {
                      if (selected == null) {
                        _snack('Pick an answer first.');
                      } else {
                        _go(_index + 1);
                      }
                    } else if (answeredAll) {
                      _submit();
                    } else {
                      // pehla bina jawab wala sawal dikhao
                      final firstMissing = _questions
                          .indexWhere((x) => !_answers.containsKey(_qid(x)));
                      _snack('Please answer every question first.');
                      if (firstMissing >= 0) _go(firstMissing);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _option(int i, String text, bool selected, int qid) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressScale(
        onTap: () => _pick(qid, i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.softBlue2 : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primaryLight : AppColors.softBlue,
              width: selected ? 2 : 1.2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primaryLight.withAlpha(50),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.primaryLight : Colors.transparent,
                  border: Border.all(
                    color:
                        selected ? AppColors.primaryLight : AppColors.textGrey,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded,
                        size: 19, color: Colors.white)
                    : Text(
                        String.fromCharCode(65 + i),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textGrey,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15.5,
                    height: 1.4,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- result ----------------

  Widget _levelMeter(int level) {
    const names = ['Beginner', 'Learner', 'Intermediate', 'Advanced', 'Expert'];
    final l = level.clamp(1, 5).toInt();
    return Row(children: [
      for (int i = 1; i <= 5; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 18,
          height: 6,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: i <= l ? (l >= 4 ? _amber : AppColors.primary) : AppColors.softBlue,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      const SizedBox(width: 6),
      Text('${names[l - 1]} question',
          style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
    ]);
  }

  Widget _resultView(Map<String, dynamic> r) {
    final was = (r['difficulty'] as num?)?.toInt() ?? 1;
    final next = (r['next_difficulty'] as num?)?.toInt() ?? was;
    final levelNote = next > was
        ? 'Level up! Your next quiz is level $next of 5.'
        : next < was
            ? 'Your next quiz is level $next of 5, to build confidence.'
            : 'Your next quiz stays at level $next of 5.';
    final score = (r['score'] as num?)?.toInt() ?? 0;
    final total = (r['total'] as num?)?.toInt() ?? 0;
    final percent = (r['percent'] as num?)?.toInt() ??
        (total == 0 ? 0 : (score * 100 / total).round());
    final points = (r['points_awarded'] as num?)?.toInt() ?? 0;
    final items = ((r['results'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final wrongCount = items.where((e) => e['is_correct'] != true).length;

    final color = percent >= 80 ? _green : (percent >= 50 ? _amber : _red);
    final headline = percent == 100
        ? 'Perfect score!'
        : percent >= 80
            ? 'Excellent work!'
            : percent >= 50
                ? 'Good effort, keep going'
                : 'Needs more practice';
    final sub = percent >= 80
        ? 'You clearly know this topic.'
        : percent >= 50
            ? 'Review the mistakes below and try again.'
            : 'Read the lessons again, then retry with new questions.';

    final shown = [
      for (int i = 0; i < items.length; i++)
        if (!_onlyWrong || items[i]['is_correct'] != true) i,
    ];

    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      children: [
        FadeSlideIn(
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(70),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                _ResultRing(percent: percent, score: score, total: total),
                const SizedBox(height: 16),
                Text(headline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(sub,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(fontSize: 14, color: Colors.white70)),
                if (points > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(38),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bolt_rounded,
                            color: Color(0xFFFFD166), size: 20),
                        const SizedBox(width: 6),
                        Text('+$points points earned',
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(levelNote,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.navy)),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: Row(
            children: [
              _statChip(Icons.check_circle_rounded, '$score', 'Correct', _green),
              const SizedBox(width: 10),
              _statChip(Icons.cancel_rounded, '$wrongCount', 'Wrong', _red),
              const SizedBox(width: 10),
              _statChip(Icons.quiz_rounded, '$total', 'Total',
                  AppColors.primaryLight),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text('Review',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  )),
            ),
            if (wrongCount > 0 && wrongCount < items.length)
              _filterChip('All', !_onlyWrong, () {
                setState(() => _onlyWrong = false);
              }),
            if (wrongCount > 0 && wrongCount < items.length) ...[
              const SizedBox(width: 8),
              _filterChip('Wrong only', _onlyWrong, () {
                setState(() => _onlyWrong = true);
              }),
            ],
          ],
        ),
        const SizedBox(height: 12),
        for (final i in shown) _reviewCard(i, items[i]),
        const SizedBox(height: 10),
        PrimaryButton(
          text: 'Try new questions',
          icon: Icons.refresh_rounded,
          onPressed: _start,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }

  Widget _statChip(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(24),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withAlpha(90)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            Text(label,
                style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? AppColors.primaryLight : AppColors.softBlue2,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : AppColors.textGrey)),
      ),
    );
  }

  Widget _reviewCard(int n, Map<String, dynamic> it) {
    final ok = it['is_correct'] == true;
    final options = ((it['options'] as List?) ?? []).map((e) => '$e').toList();
    final sel = (it['selected_index'] as num?)?.toInt();
    final correct = (it['correct_index'] as num?)?.toInt() ?? 0;
    final color = ok ? _green : _red;
    final open = _open.contains(n) || !ok; // galat jawab shuru se khule
    final explanation = ((it['explanation'] as String?) ?? '').trim();

    return FadeSlideIn(
      key: ValueKey('rev$n$_onlyWrong'),
      index: math.min(n, 6),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withAlpha(120), width: 1.4),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: ok
                ? () => setState(() {
                      if (!_open.add(n)) _open.remove(n);
                    })
                : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          color: color, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Question ${n + 1}',
                            style: TextStyle(
                                color: color, fontWeight: FontWeight.w700)),
                      ),
                      if (ok)
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textGrey),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (it['question_text'] as String?) ?? '',
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    alignment: Alignment.topCenter,
                    child: open
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              if (!ok && sel != null && sel < options.length)
                                _answerLine(
                                    Icons.close_rounded, 'Your answer',
                                    options[sel], _red),
                              if (!ok && sel == null)
                                _answerLine(Icons.remove_rounded, 'Your answer',
                                    'Not answered', _red),
                              if (correct < options.length)
                                _answerLine(Icons.check_rounded,
                                    'Correct answer', options[correct], _green),
                              if (explanation.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlue2,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.lightbulb_rounded,
                                          size: 18, color: _amber),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          explanation,
                                          style: TextStyle(
                                            color: AppColors.textGrey,
                                            height: 1.5,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _answerLine(IconData icon, String label, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text('$label: $text',
                style: TextStyle(color: color, height: 1.4, fontSize: 14.5)),
          ),
        ],
      ),
    );
  }
}

/// Result ka ghoomta hua ring + percent ginti.
class _ResultRing extends StatelessWidget {
  final int percent;
  final int score;
  final int total;
  const _ResultRing(
      {required this.percent, required this.score, required this.total});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: percent.clamp(0, 100) / 100),
        duration: const Duration(milliseconds: 1300),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => CustomPaint(
          painter: _RingPainter(v),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(v * 100).round()}%',
                    style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                Text('$score / $total',
                    style:
                        const TextStyle(fontSize: 14, color: Colors.white70)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  _RingPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withAlpha(50);
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);
    if (value > 0) {
      canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * value, false, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value;
}

/// Quiz ban raha hai: dhadakta icon + badalte tips.
class _QuizLoading extends StatefulWidget {
  const _QuizLoading();

  @override
  State<_QuizLoading> createState() => _QuizLoadingState();
}

class _QuizLoadingState extends State<_QuizLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  static const _tips = [
    'Preparing fresh questions...',
    'Reading your lessons...',
    'Mixing easy and tricky ones...',
    'Almost ready...',
  ];
  int _tip = 0;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    _rotate();
  }

  Future<void> _rotate() async {
    while (_alive) {
      await Future.delayed(const Duration(milliseconds: 2200));
      if (!_alive || !mounted) return;
      setState(() => _tip = (_tip + 1) % _tips.length);
    }
  }

  @override
  void dispose() {
    _alive = false;
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Transform.scale(
              scale: 0.9 + 0.2 * _c.value,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.brandGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha((50 + 70 * _c.value).round()),
                      blurRadius: 26,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 42),
              ),
            ),
          ),
          const SizedBox(height: 26),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              _tips[_tip],
              key: ValueKey(_tip),
              style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 15,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
