import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/widgets/voice_input.dart';
import '../../core/api/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/simple_markdown.dart';
import '../courses/data/courses_service.dart';

/// Project lab: GET /projects?course_slug=...  ->  brief + rubric dikhao,
/// user apna kaam likhe  ->  POST /projects/{id}/submit  ->  AI score + feedback.
class ProjectLabScreen extends StatefulWidget {
  final String courseSlug;
  final String courseTitle;

  const ProjectLabScreen({
    super.key,
    required this.courseSlug,
    this.courseTitle = 'Project lab',
  });

  @override
  State<ProjectLabScreen> createState() => _ProjectLabScreenState();
}

class _ProjectLabScreenState extends State<ProjectLabScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _projects = [];
  Map<String, dynamic>? _selected;

  final TextEditingController _notes = TextEditingController();
  final TextEditingController _repo = TextEditingController();
  bool _submitting = false;
  Map<String, dynamic>? _submission; // latest result

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    _repo.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.instance.get(
        '/projects',
        query: {'course_slug': widget.courseSlug},
      );
      final list = ((r as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _projects = list;
        _loading = false;
      });
      if (list.length == 1) _select(list.first);
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load the project lab. Please try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = msg;
    });
  }

  Future<void> _select(Map<String, dynamic> p) async {
    setState(() {
      _selected = p;
      _submission = null;
      _notes.clear();
      _repo.clear();
    });
    // Pehle ki submission ho to dikhao.
    try {
      final r = await ApiClient.instance.get('/projects/${p['id']}/submissions');
      if (!mounted) return;
      if (r is List && r.isNotEmpty) {
        setState(() => _submission = Map<String, dynamic>.from(r.first as Map));
      }
    } catch (_) {
      // zaroori nahi, chup raho
    }
  }

  Future<void> _submit() async {
    final p = _selected;
    if (p == null || _submitting) return;
    final text = _notes.text.trim();
    if (text.length < 10) {
      _snack('Please write at least 10 characters about your work.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final repo = _repo.text.trim();
      final r = await ApiClient.instance.post(
        '/projects/${p['id']}/submit',
        body: {
          'notes': text,
          if (repo.isNotEmpty) 'repo_url': repo,
        },
        timeout: ApiConfig.aiTimeout,
      ) as Map<String, dynamic>;
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() {
        _submission = r;
        _submitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('Could not submit. Please try again.');
    }
  }

  Future<void> _retryReview() async {
    final s = _submission;
    if (s == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      final r = await ApiClient.instance.post(
        '/projects/submissions/${s['id']}/review',
        timeout: ApiConfig.aiTimeout,
      ) as Map<String, dynamic>;
      CoursesService.notifyChanged();
      if (!mounted) return;
      setState(() {
        _submission = r;
        _submitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('Could not review right now. Try again.');
    }
  }

  void _back() {
    if (_selected != null && _projects.length > 1) {
      setState(() => _selected = null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  static const _grad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A3FA8), AppColors.primary, Color(0xFF3B8CFF)],
  );

  Color _scoreColor(int score) => score >= 70
      ? const Color(0xFF22A06B)
      : score >= 40
          ? const Color(0xFFF2A31B)
          : const Color(0xFFE5484D);

  BoxDecoration _card({Color? border}) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border ?? AppColors.softBlue, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    // Phone ka back button bhi project list par wapas laye, seedha bahar na nikle.
    final inDetail = _selected != null && _projects.length > 1;
    return PopScope(
      canPop: !inDetail,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _header(),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final sub = _selected != null
        ? ((_selected!['title'] as String?) ?? 'Project')
        : widget.courseTitle;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          8, MediaQuery.of(context).padding.top + 6, 16, 20),
      decoration: const BoxDecoration(
        gradient: _grad,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: _back,
          ),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(40),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.science_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Project Lab',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withAlpha(215), fontSize: 13.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(IconData icon, String text, {bool retry = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.softBlue2,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textGrey, fontSize: 15, height: 1.5)),
              if (retry) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: _load, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _message(Icons.cloud_off_rounded, _error!, retry: true);
    }
    if (_projects.isEmpty) {
      return _message(
        Icons.science_outlined,
        'No project lab has been created for ${widget.courseTitle} yet.',
      );
    }
    if (_selected == null) return _projectList();
    return _projectDetail(_selected!);
  }

  Widget _projectList() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            'CHOOSE A PROJECT',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w800,
              color: AppColors.textGrey,
            ),
          ),
        ),
        for (var i = 0; i < _projects.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => _select(_projects[i]),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: _card(),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: _grad,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (_projects[i]['title'] as String?) ?? 'Project',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Tap to see the brief and submit',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textGrey),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: AppColors.textGrey),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _sectionTitle(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(text,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                )),
          ],
        ),
      );

  Widget _projectDetail(Map<String, dynamic> p) {
    final rubric = ((p['rubric'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final reviewed = _submission != null && _submission!['status'] == 'reviewed';
    final total = rubric.fold<int>(
        0, (sum, r) => sum + ((r['max'] as num?)?.toInt() ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text(
          (p['title'] as String?) ?? 'Project',
          style: TextStyle(
            fontSize: 24,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(Icons.assignment_rounded, 'The brief'),
              SimpleMarkdown((p['brief'] as String?) ?? ''),
            ],
          ),
        ),
        if (rubric.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(Icons.fact_check_rounded, 'How you will be graded'),
                for (final r in rubric)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(Icons.check_circle_rounded,
                              size: 20, color: AppColors.primaryLight),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${r['criterion'] ?? ''}',
                            style: TextStyle(
                                color: AppColors.navy,
                                height: 1.4,
                                fontSize: 15),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.softBlue2,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${r['max'] ?? ''} pts',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (total > 0) ...[
                  Divider(color: AppColors.softBlue, height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Total',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy)),
                      ),
                      Text('$total pts',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (_submission != null) _resultCard(_submission!),
        if (!reviewed) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(Icons.edit_note_rounded, 'Your work'),
                Text(
                  'Explain what you built and paste your code or steps here.',
                  style: TextStyle(color: AppColors.textGrey, height: 1.4),
                ),
                const SizedBox(height: 12),
                _field(_notes, 'Write your solution...', lines: 8),
                const SizedBox(height: 12),
                _field(_repo, 'Repo link (optional)', lines: 1),
                const SizedBox(height: 18),
                PrimaryButton(
                  text: _submission == null
                      ? 'Submit for AI review'
                      : 'Submit again',
                  icon: Icons.send_rounded,
                  loading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _field(TextEditingController c, String hint, {required int lines}) {
    return TextField(
      controller: c,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 6,
      keyboardType: lines == 1 ? TextInputType.url : TextInputType.multiline,
      style: TextStyle(color: AppColors.navy, height: 1.4),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textGrey),
        suffixIcon: lines == 1 ? null : VoiceMicButton(controller: c),
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.softBlue),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.softBlue),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide:
              const BorderSide(color: AppColors.primaryLight, width: 1.6),
        ),
      ),
    );
  }

  Widget _resultCard(Map<String, dynamic> s) {
    final reviewed = s['status'] == 'reviewed';
    final score = (s['ai_score'] as num?)?.toInt();
    final points = (s['points_awarded'] as num?)?.toInt() ?? 0;
    final feedback = (s['ai_feedback'] as String?) ?? '';

    if (reviewed && score != null) {
      final color = _scoreColor(score);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: _card(border: color),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: score / 100),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => SizedBox(
                    width: 92,
                    height: 92,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: v,
                            strokeWidth: 9,
                            strokeCap: StrokeCap.round,
                            backgroundColor: color.withAlpha(36),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                        Text(
                          '${(v * 100).round()}',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        score >= 70
                            ? 'Great work!'
                            : score >= 40
                                ? 'Good effort'
                                : 'Keep improving',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text('Score $score / 100',
                          style: TextStyle(color: AppColors.textGrey)),
                      if (points > 0) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: color.withAlpha(30),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.star_rounded, size: 16, color: color),
                              const SizedBox(width: 4),
                              Text('+$points points earned',
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  )),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (feedback.isNotEmpty) ...[
              Divider(color: AppColors.softBlue, height: 28),
              _sectionTitle(Icons.auto_awesome_rounded, 'AI feedback'),
              SimpleMarkdown(feedback),
            ],
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _card(border: AppColors.primaryLight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.schedule_rounded, 'Submitted'),
          Text(
            'Your work is saved, but the AI review is not done yet.',
            style: TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            text: 'Get AI review',
            icon: Icons.auto_awesome_rounded,
            loading: _submitting,
            onPressed: _retryReview,
          ),
        ],
      ),
    );
  }
}
