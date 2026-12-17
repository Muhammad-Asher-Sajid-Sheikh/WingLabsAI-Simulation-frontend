import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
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

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  @override
  void dispose() {
    _answer.dispose();
    _scroll.dispose();
    super.dispose();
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
  });

  void _submit() {
    final text = _answer.text.trim();
    if (text.length < 20) {
      setState(() => _error = 'Explain a bit more (at least 20 characters).');
      return;
    }
    _run('Checking your plan…', () async {
      final r = await TimeTravelApi.submit(
        _case!['session_id'] as int,
        text,
        _urdu,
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
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _bg,
          title: const Text('Time Travel'),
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
        body: SafeArea(
          child: _busy != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TimePortal(size: 180, fast: true),
                      const SizedBox(height: 24),
                      _text(_busy!, size: 17),
                    ],
                  ),
                )
              : ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (_error != null) _box(_red, [_text(_error!)]),
                    if (_case == null) ..._lobbyView() else ..._caseView(),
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
  }) => Text(
    s,
    style: TextStyle(
      fontSize: size,
      height: 1.45,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
    ),
  );

  Widget _box(Color accent, List<Widget> children) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withAlpha(110)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _button(String label, VoidCallback onTap) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _cyan,
        foregroundColor: _bg,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
  );

  List<Widget> _lobbyView() {
    final topics = _topics;
    return [
      const Center(child: TimePortal(size: 150)),
      const SizedBox(height: 18),
      _text('Choose your destination', size: 24, bold: true),
      _text(
        'Read the case, find the cause and prevent the accident.',
        color: Colors.white70,
      ),
      const SizedBox(height: 18),
      if (topics == null && _error == null)
        const Center(child: CircularProgressIndicator(color: _cyan))
      else if (topics == null)
        _button('Retry', () {
          setState(() => _error = null);
          _loadTopics();
        })
      else
        for (final t in topics)
          Card(
            color: _panel,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 8,
              ),
              leading: const Icon(Icons.rocket_launch_rounded, color: _gold),
              title: _text('${t['title']}', size: 16.5, bold: true),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _start('${t['topic']}'),
            ),
          ),
    ];
  }

  List<Widget> _caseView() {
    final c = _case!;
    final r = _result;
    final done = r?['session_finished'] == true;
    final left = c['attempts_left'] as int;
    return [
      TweenAnimationBuilder<int>(
        key: ValueKey(c['session_id']),
        tween: IntTween(begin: DateTime.now().year, end: c['year'] as int),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeOutCubic,
        builder: (_, year, __) =>
            _text('$year', size: 56, color: _gold, bold: true),
      ),
      _text('${c['title']}', size: 23, bold: true),
      const SizedBox(height: 10),
      Row(
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              i < left ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _red,
              size: 20,
            ),
          const SizedBox(width: 8),
          _text('$left attempts left', color: Colors.white70),
        ],
      ),
      const SizedBox(height: 14),
      if (r != null) ..._resultView(r),
      _box(_cyan, [
        _text('${c['story']}'),
        const SizedBox(height: 10),
        _text('☁  ${c['weather']}', color: _cyan),
      ]),
      _box(_gold, [
        _text('CLUES', color: _gold, bold: true),
        for (final clue in c['clues'] as List) ...[
          const SizedBox(height: 8),
          _text('🔎  $clue'),
        ],
      ]),
      if (done) ...[
        _button('Start a new case', () => _start('${c['topic']}')),
        TextButton(
          onPressed: _lobby,
          child: const Text('Choose another topic'),
        ),
      ] else ...[
        _text('${c['task']}', bold: true),
        const SizedBox(height: 12),
        TextField(
          controller: _answer,
          minLines: 4,
          maxLines: 9,
          maxLength: 4000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'What went wrong, and what will you do?',
            filled: true,
            fillColor: _panel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Feedback in Roman Urdu'),
          value: _urdu,
          onChanged: (v) => setState(() => _urdu = v),
        ),
        _button(r == null ? 'Prevent the accident' : 'Try again', _submit),
      ],
    ];
  }

  List<Widget> _resultView(Json r) {
    final saved = r['accident_prevented'] == true;
    final color = saved ? _green : _red;
    Widget bar(String label, String key, int max) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _text('$label  ${r[key]}/$max'),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (r[key] as int) / max,
            color: color,
            backgroundColor: Colors.white12,
            minHeight: 7,
          ),
        ],
      ),
    );
    List<Widget> bullets(String title, dynamic items) => [
      if (items is List && items.isNotEmpty) ...[
        const SizedBox(height: 14),
        _text(title, color: _gold, bold: true),
        for (final i in items) _text('•  $i'),
      ],
    ];
    return [
      _box(color, [
        _text(
          saved ? 'Accident prevented! ✈️' : 'The accident still happens',
          size: 20,
          color: color,
          bold: true,
        ),
        _text('Score ${r['score']}/100', size: 30, bold: true),
        if (r['cancelled_flight'] == true)
          _text('Cancelling the flight is not accepted.', color: _gold),
        bar('Cause', 'cause_score', 40),
        bar('Solution', 'solution_score', 40),
        bar('Reasoning', 'reasoning_score', 20),
        const SizedBox(height: 14),
        _text('${r['feedback']}'),
        ...bullets('What you missed', r['missed_points']),
        if (r['actual_cause'] != null)
          ...bullets('Actual cause', [r['actual_cause']]),
        ...bullets('Recommended solutions', r['recommended_solutions']),
      ]),
    ];
  }
}
