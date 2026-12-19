import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/api/api_client.dart';
import '../../../core/widgets/voice_input.dart';
import '../../../core/constants/app_colors.dart';
import 'lab_api.dart';
import 'lab_models.dart';
import 'lab_widgets.dart';

class _Msg {
  final bool ai;
  String text;
  bool pending;
  _Msg(this.ai, this.text, {this.pending = false});
}

/// Chat jaisa screen: Tutor, Debate, Reverse Teacher, Real-World Case,
/// Teach-Back, Ask Your Notes. Jawab type hota hua (streaming) aata hai.
class LabChatScreen extends StatefulWidget {
  final String slug;
  final LabMode mode;
  const LabChatScreen({super.key, required this.slug, required this.mode});

  @override
  State<LabChatScreen> createState() => _LabChatScreenState();
}

class _LabChatScreenState extends State<LabChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_Msg> _msgs = [];
  bool _busy = false;
  bool _stop = false;
  String? _error;
  String _lastText = '';

  static final RegExp _scoreRe = RegExp(
      r'^\s*\**\s*SCORE\s*:?\s*\**\s*(\d{1,2})\s*/\s*10[\s\*\.]*',
      caseSensitive: false);

  @override
  void initState() {
    super.initState();
    LabPrefs.load();
    if (widget.mode.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run(''));
    }
  }

  @override
  void dispose() {
    _stop = true;
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;

  List<Map<String, String>> _history() {
    final out = <Map<String, String>>[];
    for (final m in _msgs) {
      if (m.text.trim().isEmpty) continue;
      out.add({'role': m.ai ? 'ai' : 'student', 'text': _cut(m.text, 4000)});
    }
    return out.length > 12 ? out.sublist(out.length - 12) : out;
  }

  /// Neeche chipke rehna: agar user khud upar scroll kar gaya to zabardasti neeche na le jao.
  void _stick({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final p = _scroll.position;
      if (force || p.maxScrollExtent - p.pixels < 180) {
        _scroll.jumpTo(p.maxScrollExtent);
      }
    });
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    _run(text);
  }

  Future<void> _run(String text) async {
    if (_busy) return;
    final req = LabRequest(
      mode: widget.mode.key,
      slug: widget.slug,
      text: text,
      history: _history(), // naya message add hone se PEHLE
      urdu: LabPrefs.urdu.value,
    );
    final reply = _Msg(true, '', pending: true);
    setState(() {
      _error = null;
      _lastText = text;
      _busy = true;
      _stop = false;
      if (text.isNotEmpty) _msgs.add(_Msg(false, text));
      _msgs.add(reply);
    });
    _input.clear();
    _stick(force: true);

    try {
      await for (final piece in LabApi.stream(req)) {
        if (!mounted) return;
        if (_stop) break;
        setState(() {
          reply.text += piece;
          reply.pending = false;
        });
        _stick();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          reply.pending = false;
          _busy = false;
          if (reply.text.trim().isEmpty) _msgs.remove(reply);
        });
      }
    }
  }

  void _retry() {
    if (_busy) return;
    if (_msgs.isNotEmpty && _msgs.last.ai) _msgs.removeLast();
    if (_lastText.isNotEmpty && _msgs.isNotEmpty && !_msgs.last.ai) {
      _msgs.removeLast();
    }
    setState(() => _error = null);
    _run(_lastText);
  }

  void _regenerate() {
    if (_busy || _msgs.isEmpty || !_msgs.last.ai) return;
    _msgs.removeLast();
    var text = '';
    if (_msgs.isNotEmpty && !_msgs.last.ai) text = _msgs.removeLast().text;
    setState(() {});
    _run(text);
  }

  void _clear() {
    setState(() {
      _msgs.clear();
      _error = null;
    });
    if (widget.mode.autoStart) _run('');
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mode;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            LabTopBar(
              mode: m,
              actions: [
                if (_msgs.isNotEmpty && !_busy)
                  IconButton(
                    tooltip: m.autoStart ? 'New case' : 'Clear chat',
                    icon: Icon(
                        m.autoStart
                            ? Icons.refresh_rounded
                            : Icons.delete_sweep_rounded,
                        color: AppColors.textGrey),
                    onPressed: _clear,
                  ),
              ],
            ),
            Expanded(child: _msgs.isEmpty ? _empty(m) : _list(m)),
            if (_error != null) LabErrorBar(message: _error!, onRetry: _retry),
            _composer(m),
          ],
        ),
      ),
    );
  }

  // ---------------- khali screen ----------------

  Widget _empty(LabMode m) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
      children: [
        Center(
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [m.color.withAlpha(60), m.color.withAlpha(18)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(m.icon, size: 44, color: m.color),
          ),
        ),
        const SizedBox(height: 20),
        Text(m.title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
        const SizedBox(height: 8),
        Text(m.intro,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14.5, height: 1.5, color: AppColors.textGrey)),
        if (m.starters.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text('TRY ONE',
              style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textGrey)),
          const SizedBox(height: 10),
          for (final s in m.starters)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PressScale(
                onTap: () => _run(s),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: m.color.withAlpha(90)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s,
                            style: TextStyle(
                                fontSize: 14.5,
                                height: 1.35,
                                color: AppColors.navy,
                                fontWeight: FontWeight.w600)),
                      ),
                      Icon(Icons.north_east_rounded, size: 18, color: m.color),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  // ---------------- messages ----------------

  Widget _list(LabMode m) {
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      itemCount: _msgs.length,
      itemBuilder: (_, i) {
        final msg = _msgs[i];
        if (!msg.ai) return StudentBubble(msg.text);
        return _aiItem(m, msg, i == _msgs.length - 1);
      },
    );
  }

  Widget _aiItem(LabMode m, _Msg msg, bool isLast) {
    var body = msg.text;
    int? score;
    if (m.key == 'teachback') {
      final hit = _scoreRe.firstMatch(body);
      if (hit != null) {
        final n = int.tryParse(hit.group(1) ?? '');
        if (n != null) score = n > 10 ? 10 : n;
        body = body.substring(hit.end);
      }
    }
    // "SCORE: 7" aa chuka magar "/10" abhi nahi: dots dikhao, adhoori line nahi.
    final waiting = msg.pending ||
        (m.key == 'teachback' &&
            score == null &&
            body.trimLeft().toUpperCase().startsWith('SCORE') &&
            body.length < 24);
    final done = isLast && !_busy && !waiting && body.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (score != null) ScoreRing(score: score),
        if (waiting || body.trim().isNotEmpty)
          AiBubble(text: body, mode: m, typing: waiting),
        if (done)
          Padding(
            padding: const EdgeInsets.only(left: 36, bottom: 12),
            child: Wrap(
              spacing: 2,
              runSpacing: 4,
              children: [
                MiniAction(
                  icon: Icons.copy_rounded,
                  label: 'Copy',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: body));
                    labSnack(context, 'Copied');
                  },
                ),
                MiniAction(
                  icon: Icons.refresh_rounded,
                  label: 'Regenerate',
                  onTap: _regenerate,
                ),
                if (m.key == 'case')
                  for (final o in const ['A', 'B', 'C'])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ActionChip(
                        label: Text('Option $o'),
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w700, color: m.color),
                        side: BorderSide(color: m.color.withAlpha(110)),
                        backgroundColor: m.color.withAlpha(24),
                        onPressed: () => _run('I choose option $o'),
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------------- input ----------------

  Widget _composer(LabMode m) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.softBlue)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: m.inputLines,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              style: TextStyle(color: AppColors.navy, height: 1.4),
              decoration: InputDecoration(
                hintText: m.hint,
                hintStyle: TextStyle(color: AppColors.textGrey),
                filled: true,
                fillColor: AppColors.softBlue2,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: m.color, width: 1.4),
                ),
              ),
            ),
          ),
          VoiceMicButton(controller: _input, color: m.color, size: 26),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _input,
            builder: (_, v, __) {
              final canSend = v.text.trim().isNotEmpty;
              if (_busy) {
                return _roundBtn(
                  color: const Color(0xFFE5484D),
                  icon: Icons.stop_rounded,
                  onTap: () => setState(() => _stop = true),
                );
              }
              return _roundBtn(
                color: canSend ? m.color : AppColors.softBlue,
                icon: Icons.arrow_upward_rounded,
                onTap: canSend ? _send : null,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(
      {required Color color, required IconData icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}
