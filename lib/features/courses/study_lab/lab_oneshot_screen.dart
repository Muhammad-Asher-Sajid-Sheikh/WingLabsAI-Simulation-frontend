import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/api/api_client.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/simple_markdown.dart';
import '../../quiz/quiz_screen.dart';
import 'lab_api.dart';
import 'lab_models.dart';
import 'lab_widgets.dart';

class _Step {
  String title;
  String body;
  _Step(this.title, this.body);
}

/// Aik button, aik jawab: Learning Path (timeline) aur Weakness Detector.
class LabOneShotScreen extends StatefulWidget {
  final String slug;
  final String courseTitle;
  final LabMode mode;
  const LabOneShotScreen({
    super.key,
    required this.slug,
    required this.courseTitle,
    required this.mode,
  });

  @override
  State<LabOneShotScreen> createState() => _LabOneShotScreenState();
}

class _LabOneShotScreenState extends State<LabOneShotScreen> {
  final ScrollController _scroll = ScrollController();
  String _text = '';
  bool _busy = false;
  bool _started = false;
  bool _stop = false;
  String? _error;
  final Set<int> _done = {}; // roadmap: tick kiye hue steps

  bool get _isRoadmap => widget.mode.key == 'roadmap';

  @override
  void initState() {
    super.initState();
    LabPrefs.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
  }

  @override
  void dispose() {
    _stop = true;
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _started = true;
      _stop = false;
      _error = null;
      _text = '';
      _done.clear();
    });
    final req = LabRequest(
      mode: widget.mode.key,
      slug: widget.slug,
      urdu: LabPrefs.urdu.value,
    );
    try {
      await for (final piece in LabApi.stream(req)) {
        if (!mounted) return;
        if (_stop) break;
        setState(() => _text += piece);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------------- roadmap ko steps mein todna ----------------

  List<_Step> _parseSteps(String t) {
    final numbered = RegExp(r'^\s*(\d+)[\.\)]\s+(.*)$');
    final bold = RegExp(r'^\*\*(.+?)\*\*\s*[-–—:]*\s*(.*)$');
    final out = <_Step>[];
    for (final raw in t.split('\n')) {
      final m = numbered.firstMatch(raw);
      if (m != null) {
        final line = (m.group(2) ?? '').trim();
        var title = line;
        var body = '';
        final b = bold.firstMatch(line);
        if (b != null) {
          title = (b.group(1) ?? '').trim();
          body = (b.group(2) ?? '').trim();
        }
        title = title.replaceAll('*', '').replaceAll(RegExp(r'[:\s]+$'), '');
        out.add(_Step(title, body.replaceAll('**', '')));
      } else if (out.isNotEmpty &&
          raw.trim().isNotEmpty &&
          !raw.trim().startsWith('#')) {
        final extra =
            raw.trim().replaceFirst(RegExp(r'^[-•*]\s*'), '').replaceAll('**', '');
        out.last.body = '${out.last.body} $extra'.trim();
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mode;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            LabTopBar(mode: m),
            Expanded(child: _body(m)),
          ],
        ),
      ),
    );
  }

  Widget _body(LabMode m) {
    if (!_started || (_busy && _text.isEmpty)) {
      return LabCenterMessage(
        icon: m.icon,
        color: m.color,
        title: _isRoadmap ? 'Building your path...' : 'Checking your answers...',
        body: m.intro,
        loading: true,
      );
    }
    if (_error != null && _text.trim().isEmpty) {
      return LabCenterMessage(
        icon: Icons.cloud_off_rounded,
        color: const Color(0xFFE5484D),
        title: 'Could not finish',
        body: _error,
        buttonText: 'Try again',
        onPressed: _generate,
      );
    }

    final steps = _isRoadmap ? _parseSteps(_text) : const <_Step>[];
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: [
        _header(m, steps.length),
        const SizedBox(height: 16),
        if (_isRoadmap && steps.length >= 2)
          ..._timeline(m, steps)
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.softBlue),
            ),
            child: SelectionArea(child: SimpleMarkdown(_text)),
          ),
        if (_busy)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(child: TypingDots(color: m.color)),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: LabErrorBar(message: _error!, onRetry: _generate),
          ),
        if (!_busy) ...[
          const SizedBox(height: 18),
          if (!_isRoadmap) _quizButton(m),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MiniAction(
                icon: Icons.copy_rounded,
                label: 'Copy',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: _text));
                  labSnack(context, 'Copied');
                },
              ),
              MiniAction(
                icon: Icons.refresh_rounded,
                label: 'Regenerate',
                onTap: _generate,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _header(LabMode m, int stepCount) {
    final isRoad = _isRoadmap && stepCount >= 2;
    final doneCount = _done.where((i) => i < stepCount).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [m.color, m.color.withAlpha(190)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: m.color.withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(46),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(m.icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isRoadmap ? 'Your learning path' : 'What to revise',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.courseTitle.isEmpty
                      ? m.tagline
                      : widget.courseTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13.5, color: Colors.white.withAlpha(220)),
                ),
                if (isRoad) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: doneCount / stepCount,
                      minHeight: 7,
                      backgroundColor: Colors.white.withAlpha(60),
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text('$doneCount of $stepCount steps done',
                      style: TextStyle(
                          fontSize: 12, color: Colors.white.withAlpha(230))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _timeline(LabMode m, List<_Step> steps) {
    final out = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      final done = _done.contains(i);
      final last = i == steps.length - 1;
      out.add(
        FadeSlideIn(
          key: ValueKey('step$i'),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 40,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? const Color(0xFF1FA971) : m.color,
                        ),
                        child: done
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 20)
                            : Text('${i + 1}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800)),
                      ),
                      if (!last)
                        Expanded(
                          child: Container(
                            width: 3,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: m.color.withAlpha(60),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: PressScale(
                      onTap: () => setState(() {
                        if (!_done.add(i)) _done.remove(i);
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xFF1FA971).withAlpha(22)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: done
                                ? const Color(0xFF1FA971).withAlpha(120)
                                : AppColors.softBlue,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            if (s.body.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                s.body,
                                style: TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: AppColors.textGrey),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return out;
  }

  Widget _quizButton(LabMode m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: m.color,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          ),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => QuizScreen(
              courseSlug: widget.slug,
              title: widget.courseTitle.isEmpty ? 'Quiz' : widget.courseTitle,
            ),
          )),
          icon: const Icon(Icons.quiz_rounded),
          label: const Text('Practice with a quiz',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
        ),
      ),
    );
  }
}
