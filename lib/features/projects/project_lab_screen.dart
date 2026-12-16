import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                      onPressed: _back,
                    ),
                    Expanded(
                      child: Text(
                        'Project lab',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text, {bool retry = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: AppColors.textGrey),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textGrey, fontSize: 15, height: 1.5)),
              if (retry) ...[
                const SizedBox(height: 16),
                TextButton(onPressed: _load, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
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
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      children: [
        for (final p in _projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _select(p),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.softBlue, width: 1.2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        (p['title'] as String?) ?? 'Project',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppColors.navy),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _projectDetail(Map<String, dynamic> p) {
    final rubric = ((p['rubric'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final reviewed = _submission != null && _submission!['status'] == 'reviewed';

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      children: [
        Text(
          (p['title'] as String?) ?? 'Project',
          style: TextStyle(
            fontSize: 25,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        SimpleMarkdown((p['brief'] as String?) ?? ''),
        if (rubric.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('How you will be graded',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              )),
          const SizedBox(height: 8),
          for (final r in rubric)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      size: 20, color: AppColors.primaryLight),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${r['criterion'] ?? ''}',
                      style: TextStyle(
                          color: AppColors.navy, height: 1.4, fontSize: 15),
                    ),
                  ),
                  Text(
                    '${r['max'] ?? ''} pts',
                    style: TextStyle(
                        color: AppColors.textGrey, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 22),
        if (_submission != null) _resultCard(_submission!),
        if (!reviewed) ...[
          const SizedBox(height: 8),
          Text('Your work',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              )),
          const SizedBox(height: 4),
          Text(
            'Explain what you built and paste your code or steps here.',
            style: TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
          const SizedBox(height: 10),
          _field(_notes, 'Write your solution...', lines: 8),
          const SizedBox(height: 12),
          _field(_repo, 'Repo link (optional)', lines: 1),
          const SizedBox(height: 18),
          PrimaryButton(
            text: _submission == null ? 'Submit for AI review' : 'Submit again',
            icon: Icons.send_rounded,
            loading: _submitting,
            onPressed: _submit,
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
        filled: true,
        fillColor: AppColors.surface,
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

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryLight, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reviewed && score != null) ...[
            Text(
              '$score / 100',
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryLight,
              ),
            ),
            if (points > 0)
              Text('+$points points earned',
                  style: TextStyle(
                      color: AppColors.textGrey, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            SimpleMarkdown(feedback),
          ] else ...[
            Text('Submitted',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                )),
            const SizedBox(height: 6),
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
        ],
      ),
    );
  }
}
