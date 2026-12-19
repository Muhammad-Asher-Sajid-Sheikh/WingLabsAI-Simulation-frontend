import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/api/api_client.dart';
import '../../core/widgets/action_button.dart';
import 'data/time_travel_api.dart';
import 'widgets/time_travel_home_card.dart';

const _bg = Color(0xFF080C22);
const _panel = Color(0xFF141A3D);
const _cyan = Color(0xFF5CE1FF);
const _gold = Color(0xFFFFC857);
const _green = Color(0xFF4ADE80);
const _red = Color(0xFFFF6B6B);

class TimeTravelScreen extends StatefulWidget {
  const TimeTravelScreen({super.key});

  @override
  State<TimeTravelScreen> createState() => _TimeTravelScreenState();
}

class _TimeTravelScreenState extends State<TimeTravelScreen> {
  final _answer = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);

  List<Json>? _topics;
  Json? _case;
  Json? _result;
  String? _error;
  String? _busy; // null = free, warna loading ka message
  bool _urdu = false;

  // Voice to text
  final _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _listening = false;
  bool _voiceUsed = false; // answer dictate hua to backend ko 'voice' bhejo
  String _beforeVoice = '';

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  @override
  void dispose() {
    _speech.cancel();
    _answer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Mic button: bolna shuru / band. Text answer box mein hi likha jata hai.
  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
      if (!_speechReady) {
        if (mounted) {
          setState(() => _error =
              'Voice input is not available. Please allow microphone access.');
        }
        return;
      }
    }
    FocusScope.of(context).unfocus();
    final t = _answer.text.trimRight();
    _beforeVoice = t.isEmpty ? '' : '$t ';
    setState(() {
      _listening = true;
      _error = null;
    });
    await _speech.listen(
      onResult: (r) {
        final text = '$_beforeVoice${r.recognizedWords}';
        _answer.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        if (r.recognizedWords.isNotEmpty) _voiceUsed = true;
        if (r.finalResult && mounted) setState(() => _listening = false);
      },
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 6),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
      ),
    );
  }

  /// Har backend call yahan se: loading, error aur double tap sab handle.
  Future<void> _run(String message, Future<void> Function() job) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = message;
      _error = null;
    });
    try {
      await job();
    } on ApiException catch (e) {
      _error = e.message;
      // 404/409: case band ho chuka, naya Start karna hoga.
      if (e.statusCode == 404 || e.statusCode == 409) _case = null;
    } catch (_) {
      _error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() => _busy = null);
  }

  Future<void> _loadTopics() async {
    try {
      final t = await TimeTravelApi.topics();
      if (mounted) setState(() => _topics = t);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load topics.');
    }
  }

  void _start(String topic) => _run('Travelling back in time…', () async {
    final c = await TimeTravelApi.start(topic);
    _case = c;
    _result = null;
    _answer.clear();
    _voiceUsed = false;
  });

  void _submit() {
    final text = _answer.text.trim();
    if (text.length < 20) {
      setState(() => _error = 'Explain a bit more (at least 20 characters).');
      return;
    }
    if (_listening) {
      _speech.stop();
      _listening = false;
    }
    final mode = _voiceUsed ? 'voice' : 'text';
    _run('Checking your plan…', () async {
      final r = await TimeTravelApi.submit(
        _case!['session_id'] as int,
        text,
        _urdu,
        mode,
      );
      _result = r;
      _case!['attempts_left'] = r['attempts_left'];
      HapticFeedback.heavyImpact();
    });
  }

  void _lobby() => setState(() {
    _case = null;
    _result = null;
    _error = null;
  });

  Future<void> _history() async {
    final future = TimeTravelApi.history();
    await showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (_) => FutureBuilder<List<Json>>(
        future: future,
        builder: (_, snap) {
          final rows = snap.data;
          if (rows == null || rows.isEmpty) {
            return SizedBox(
              height: 180,
              child: Center(
                child: snap.hasError
                    ? _text('Could not load history.')
                    : rows == null
                    ? const CircularProgressIndicator(color: _cyan)
                    : _text('No attempts yet.'),
              ),
            );
          }
          return ListView(
            children: [
              for (final a in rows)
                ListTile(
                  leading: Icon(
                    a['accident_prevented'] == true
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    color: a['accident_prevented'] == true ? _green : _gold,
                  ),
                  title: _text('${a['scenario_id']}'.replaceAll('-', ' ')),
                  subtitle: Text(
                    '${a['answer']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54),
                  ),
                  trailing: _text('${a['score']}/100'),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: _cyan,
        scaffoldBackgroundColor: _bg,
      ),
      // Back dabane par pehle screen ke andar peeche jao (case -> topics),
      // sirf topics list par hi poori screen band ho (home par wapas).
      child: PopScope(
        canPop: _case == null,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_busy == null) _lobby();
        },
        child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: const Text(
            'Time Travel',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5),
          ),
          actions: [
            if (_case != null && _busy == null)
              IconButton(
                tooltip: 'Topics',
                onPressed: _lobby,
                icon: const Icon(Icons.grid_view_rounded),
              ),
            IconButton(
              tooltip: 'My attempts',
              onPressed: _history,
              icon: const Icon(Icons.history_rounded),
            ),
          ],
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: _SpaceBackdrop()),
            SafeArea(
              child: _busy != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _glow(const TimePortal(size: 180, fast: true)),
                          const SizedBox(height: 28),
                          _text(_busy!, size: 17, bold: true),
                          const SizedBox(height: 6),
                          _text('Please wait a moment…', color: Colors.white54),
                        ],
                      ),
                    )
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        if (_error != null)
                          _box(_red, [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.error_outline_rounded,
                                    color: _red, size: 22),
                                const SizedBox(width: 10),
                                Expanded(child: _text(_error!)),
                              ],
                            ),
                          ]),
                        if (_case == null) ..._lobbyView() else ..._caseView(),
                      ],
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _text(
    String s, {
    double size = 14.5,
    Color color = Colors.white,
    bool bold = false,
    TextAlign? align,
  }) => Text(
    s,
    textAlign: align,
    style: TextStyle(
      fontSize: size,
      height: 1.45,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
    ),
  );

  /// Soft coloured glow behind the spinning portal.
  Widget _glow(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(color: _cyan.withAlpha(60), blurRadius: 50, spreadRadius: 4),
        BoxShadow(color: _gold.withAlpha(30), blurRadius: 80, spreadRadius: 8),
      ],
    ),
    child: child,
  );

  Widget _box(Color accent, List<Widget> children) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withAlpha(34), _panel],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withAlpha(120)),
      boxShadow: [
        BoxShadow(
          color: accent.withAlpha(26),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _label(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _pill(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: color.withAlpha(28),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withAlpha(90)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            softWrap: true,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _button(String label, VoidCallback onTap) => ActionButton(
    label: label,
    onTap: onTap,
    icon: Icons.rocket_launch_rounded,
    colors: const [Color(0xFF4F8DFF), Color(0xFF7C4DFF)],
  );

  // ------------------------------ lobby ------------------------------

  Widget _topicCard(int i, Json t) => _FadeIn(
    delay: i * 90,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF212A6B), _panel],
          ),
          border: Border.all(color: _cyan.withAlpha(70)),
          boxShadow: [
            BoxShadow(
              color: _cyan.withAlpha(22),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _start('${t['topic']}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gold, Color(0xFFFF9F43)],
                    ),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: _bg,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _text('${t['title']}', size: 17, bold: true),
                      const SizedBox(height: 2),
                      _text(
                        'Tap to start a new case',
                        size: 12.5,
                        color: Colors.white54,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _cyan.withAlpha(30),
                  ),
                  child: const Icon(
                    Icons.rocket_launch_rounded,
                    color: _cyan,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _lobbyView() {
    final topics = _topics;
    return [
      const SizedBox(height: 6),
      Center(child: _glow(const TimePortal(size: 150))),
      const SizedBox(height: 22),
      _text('Choose your destination',
          size: 27, bold: true, align: TextAlign.center),
      const SizedBox(height: 6),
      _text(
        'Read the case, find the cause and prevent the accident.',
        color: Colors.white70,
        align: TextAlign.center,
      ),
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _pill(Icons.history_toggle_off_rounded, 'Travel back', _cyan),
          _pill(Icons.search_rounded, 'Find the cause', _gold),
          _pill(Icons.favorite_rounded, '3 attempts', _red),
        ],
      ),
      const SizedBox(height: 24),
      if (topics == null && _error == null)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(color: _cyan),
          ),
        )
      else if (topics == null)
        _button('Retry', () {
          setState(() => _error = null);
          _loadTopics();
        })
      else
        for (var i = 0; i < topics.length; i++) _topicCard(i, topics[i]),
    ];
  }

  // ------------------------------ case ------------------------------

  List<Widget> _caseView() {
    final c = _case!;
    final r = _result;
    final done = r?['session_finished'] == true;
    final left = c['attempts_left'] as int;
    final clues = (c['clues'] as List).map((e) => '$e').toList();
    return [
      // era banner
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A0F2C), Color(0xFF2A1C6B), Color(0xFF0F5BD8)],
          ),
          boxShadow: [
            BoxShadow(
              color: _cyan.withAlpha(30),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            const Text(
              'YOU HAVE TRAVELLED TO',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 11.5,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
            TweenAnimationBuilder<int>(
              key: ValueKey(c['session_id']),
              tween: IntTween(
                begin: DateTime.now().year,
                end: c['year'] as int,
              ),
              duration: const Duration(milliseconds: 1600),
              curve: Curves.easeOutCubic,
              builder: (_, year, __) => Text(
                '$year',
                style: const TextStyle(
                  color: _gold,
                  fontSize: 64,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Color(0x99FFC857), blurRadius: 24)],
                ),
              ),
            ),
            _text(
              '${c['title']}',
              size: 21,
              bold: true,
              align: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 4,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      i < left
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _red,
                      size: 22,
                    ),
                  ),
                const SizedBox(width: 8),
                _text('$left attempts left', color: Colors.white70),
              ],
            ),
          ],
        ),
      ),
      if (r != null) ..._resultView(r),
      _box(_cyan, [
        _label(Icons.menu_book_rounded, 'THE CASE', _cyan),
        _text('${c['story']}'),
        const SizedBox(height: 12),
        _pill(Icons.cloud_rounded, '${c['weather']}', _cyan),
      ]),
      _box(_gold, [
        _label(Icons.search_rounded, 'CLUES', _gold),
        for (var i = 0; i < clues.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _gold.withAlpha(40),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: _text(clues[i])),
              ],
            ),
          ),
      ]),
      if (done) ...[
        _button('Start a new case', () => _start('${c['topic']}')),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: _lobby,
            child: const Text('Choose another topic'),
          ),
        ),
      ] else ...[
        const SizedBox(height: 4),
        _label(Icons.flag_rounded, 'YOUR MISSION', _green),
        _text('${c['task']}', bold: true),
        const SizedBox(height: 12),
        TextField(
          controller: _answer,
          minLines: 4,
          maxLines: 9,
          maxLength: 4000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: _listening
                ? 'Listening… speak now'
                : 'What went wrong, and what will you do?',
            hintStyle: const TextStyle(color: Colors.white38),
            suffixIcon: IconButton(
              tooltip: _listening ? 'Stop' : 'Speak your answer',
              onPressed: _toggleMic,
              icon: Icon(
                _listening ? Icons.stop_circle_rounded : Icons.mic_rounded,
                color: _listening ? _red : _cyan,
                size: 28,
              ),
            ),
            filled: true,
            fillColor: _panel,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: _cyan, width: 1.6),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            secondary: const Icon(Icons.translate_rounded, color: _gold),
            title: const Text('Feedback in Roman Urdu', overflow: TextOverflow.ellipsis),
            value: _urdu,
            activeTrackColor: _cyan,
            onChanged: (v) => setState(() => _urdu = v),
          ),
        ),
        const SizedBox(height: 16),
        _button(r == null ? 'Prevent the accident' : 'Try again', _submit),
      ],
    ];
  }

  // ------------------------------ result ------------------------------

  List<Widget> _resultView(Json r) {
    final saved = r['accident_prevented'] == true;
    final color = saved ? _green : _red;
    final score = (r['score'] as num).toInt();

    Widget bar(String label, String key, int max) {
      final v = (r[key] as num).toInt();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _text(label, color: Colors.white70)),
                _text('$v/$max', bold: true),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: 0.0,
                  end: max == 0 ? 0.0 : v / max,
                ),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => LinearProgressIndicator(
                  value: val,
                  color: color,
                  backgroundColor: Colors.white12,
                  minHeight: 8,
                ),
              ),
            ),
          ],
        ),
      );
    }

    List<Widget> bullets(String title, dynamic items) => [
      if (items is List && items.isNotEmpty) ...[
        const SizedBox(height: 16),
        _label(Icons.bolt_rounded, title.toUpperCase(), _gold),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _text('•  $i'),
          ),
      ],
    ];

    return [
      _box(color, [
        Row(
          children: [
            _ScoreRing(score: score, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _text(
                    saved ? 'Accident prevented! ✈️' : 'The accident still happens',
                    size: 19,
                    color: color,
                    bold: true,
                  ),
                  if (r['cancelled_flight'] == true) ...[
                    const SizedBox(height: 4),
                    _text('Cancelling the flight is not accepted.',
                        color: _gold, size: 13),
                  ],
                ],
              ),
            ),
          ],
        ),
        bar('Cause', 'cause_score', 40),
        bar('Solution', 'solution_score', 40),
        bar('Reasoning', 'reasoning_score', 20),
        const SizedBox(height: 16),
        _label(Icons.chat_bubble_outline_rounded, 'FEEDBACK', color),
        _text('${r['feedback']}'),
        ...bullets('What you missed', r['missed_points']),
        if (r['actual_cause'] != null)
          ...bullets('Actual cause', [r['actual_cause']]),
        ...bullets('Recommended solutions', r['recommended_solutions']),
      ]),
    ];
  }
}

/// Circular score (0-100) that animates up when the result appears.
class _ScoreRing extends StatelessWidget {
  final int score;
  final Color color;
  const _ScoreRing({required this.score, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 96,
    child: TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0.0,
        end: (score / 100).clamp(0.0, 1.0).toDouble(),
      ),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: 9,
              color: color,
              backgroundColor: Colors.white12,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(v * 100).round()}',
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                'of 100',
                style: TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Fade + slide-up entrance, staggered by [delay] ms.
class _FadeIn extends StatelessWidget {
  final int delay;
  final Widget child;
  const _FadeIn({required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    final total = 450 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

/// Deep-space gradient with a fixed field of faint stars.
class _SpaceBackdrop extends StatelessWidget {
  const _SpaceBackdrop();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_bg, Color(0xFF0E1240), Color(0xFF1A1052)],
      ),
    ),
    child: CustomPaint(painter: _StarsPainter()),
  );
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(11);
    final paint = Paint();
    for (var i = 0; i < 55; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 0.5 + rnd.nextDouble() * 1.3;
      paint.color = Colors.white.withAlpha(40 + rnd.nextInt(110));
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => false;
}
