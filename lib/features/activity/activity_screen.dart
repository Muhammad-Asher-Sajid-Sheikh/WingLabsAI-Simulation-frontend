import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../simulation/simulation_screen.dart';

/// Backend: GET /quiz/history, GET /progress/summary aur GET /simulation/me
/// (flight simulator). 404 ya khali data = "abhi kuch nahi" (error nahi).
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('My Activity'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.quiz_rounded), text: 'Quizzes'),
            Tab(icon: Icon(Icons.flight_takeoff_rounded), text: 'Simulator'),
          ]),
        ),
        body: const TabBarView(children: [_QuizTab(), _SimTab()]),
      ),
    );
  }
}

// ---------------------------------------------------------------- helpers

String _date(Object? iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

/// 404 / "not found" ko khali data samjho.
bool _isNotFound(Object e) =>
    (e is ApiException && e.statusCode == 404) ||
    e.toString().toLowerCase().contains('not found');

Future<T> _orEmpty<T>(Future<T> Function() load, T empty) async {
  try {
    return await load();
  } catch (e) {
    if (_isNotFound(e)) return empty;
    rethrow;
  }
}

List _list(Object? v) => v is List ? v : const [];

// ------------------------------------------------------------ shared UI

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.softBlue),
        ),
        child: child,
      );
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _Stat(this.icon, this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle, trailing;
  const _Row(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle,
      required this.trailing});
  @override
  Widget build(BuildContext context) => _Card(
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: AppColors.navy, fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(trailing,
              style: TextStyle(
                  color: AppColors.navy, fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
      );
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final String? action;
  final VoidCallback? onAction;
  const _Empty(this.icon, this.title, this.text, {this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 60, 32, 20),
        child: Column(children: [
          Icon(icon, size: 56, color: AppColors.primaryLight),
          const SizedBox(height: 14),
          Text(title,
              style: TextStyle(
                  color: AppColors.navy, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textGrey, height: 1.4)),
          if (action != null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(action!)),
          ],
        ]),
      );
}

/// Load + pull-to-refresh + loading / error (retry) states.
class _Loader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  const _Loader({required this.load, required this.builder});
  @override
  State<_Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<_Loader<T>> {
  late Future<T> _future = widget.load();

  Future<void> _refresh() async {
    ApiClient.instance.clearCache();
    setState(() => _future = widget.load());
    try {
      await _future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<T>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                _Empty(Icons.cloud_off_rounded, 'Something went wrong',
                    '${snap.error}',
                    action: 'Try again', onAction: _refresh),
              ],
            );
          }
          return widget.builder(context, snap.data as T);
        },
      ),
    );
  }
}

// ------------------------------------------------------------------ quizzes

class _QuizData {
  final List quizzes;
  final Map<dynamic, String> titles;
  _QuizData(this.quizzes, this.titles);
}

Future<_QuizData> _loadQuizzes() async {
  final history = await _orEmpty<dynamic>(
      () => ApiClient.instance.get('/quiz/history'), const []);
  Map<dynamic, String> titles = {};
  try {
    final s = await ApiClient.instance.get('/progress/summary');
    titles = {
      for (final c in _list(s is Map ? s['courses'] : null))
        c['course_id']: '${c['title']}',
    };
  } catch (_) {/* titles optional */}
  return _QuizData(_list(history), titles);
}

class _QuizTab extends StatelessWidget {
  const _QuizTab();
  @override
  Widget build(BuildContext context) {
    return _Loader<_QuizData>(
      load: _loadQuizzes,
      builder: (context, d) {
        if (d.quizzes.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              _Empty(Icons.quiz_rounded, 'No quizzes yet',
                  'Take a quiz from any course and your results will show up here.'),
            ],
          );
        }
        final done = d.quizzes.where((q) => q['submitted'] == true).toList();
        double avg = 0;
        for (final q in done) {
          final t = (q['total'] as num?) ?? 0;
          if (t > 0) avg += ((q['score'] as num?) ?? 0) / t;
        }
        final avgPct = done.isEmpty ? 0 : (avg / done.length * 100).round();
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              _Stat(Icons.assignment_turned_in_rounded, '${done.length}', 'Quizzes\ncompleted'),
              const SizedBox(width: 10),
              _Stat(Icons.percent_rounded, '$avgPct%', 'Average\nscore'),
            ]),
            const SizedBox(height: 16),
            for (final q in d.quizzes)
              _Row(
                icon: q['submitted'] == true
                    ? Icons.check_circle_rounded
                    : Icons.hourglass_bottom_rounded,
                color: q['submitted'] == true
                    ? const Color(0xFF12A38E)
                    : const Color(0xFFD97E12),
                title: d.titles[q['course_id']] ?? 'Quiz',
                subtitle: '${_date(q['created_at'])}  •  Level ${q['difficulty'] ?? '-'}',
                trailing: q['submitted'] == true
                    ? '${q['score']}/${q['total']}'
                    : 'Pending',
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- simulator

class _SimData {
  final Object? best;
  final List<Map> flights;
  _SimData(this.best, this.flights);
}

Future<_SimData> _loadFlights() async {
  final r = await _orEmpty<dynamic>(
      () => ApiClient.instance.get('/simulation/me'), const {});
  final m = r is Map ? r : const {};
  final flights = <Map>[
    for (final x in _list(m['results'])) {...x as Map, '_kind': 'result'},
    for (final x in _list(m['scores'])) {...x as Map, '_kind': 'score'},
  ]..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
  return _SimData(m['best_score'], flights);
}

class _SimTab extends StatelessWidget {
  const _SimTab();

  void _play(BuildContext c) => Navigator.of(c)
      .push(MaterialPageRoute(builder: (_) => const SimulationScreen()));

  @override
  Widget build(BuildContext context) {
    return _Loader<_SimData>(
      load: _loadFlights,
      builder: (context, d) {
        if (d.flights.isEmpty && d.best == null) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _Empty(Icons.flight_takeoff_rounded, 'No flights yet',
                  'Play the WingLabs AI Simulation and your flight scores will appear here.',
                  action: 'Play simulation', onAction: () => _play(context)),
            ],
          );
        }
        final nums = d.flights.map((f) => (f['score'] as num?) ?? 0).toList();
        final avg = nums.isEmpty
            ? 0
            : (nums.reduce((a, b) => a + b) / nums.length).round();
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              _Stat(Icons.emoji_events_rounded, '${d.best ?? '-'}', 'Best\nscore'),
              const SizedBox(width: 10),
              _Stat(Icons.flight_rounded, '${d.flights.length}', 'Total\nflights'),
              const SizedBox(width: 10),
              _Stat(Icons.speed_rounded, '$avg', 'Average\nscore'),
            ]),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _play(context),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play simulation'),
            ),
            const SizedBox(height: 16),
            for (final f in d.flights)
              _Row(
                icon: f['_kind'] == 'result'
                    ? Icons.flight_rounded
                    : Icons.flight_takeoff_rounded,
                color: AppColors.primaryLight,
                title: f['_kind'] == 'result' &&
                        '${f['notes'] ?? ''}'.trim().isNotEmpty
                    ? '${f['notes']}'
                    : 'Flight',
                subtitle: _date(f['created_at']),
                trailing: '${f['score'] ?? '-'}',
              ),
          ],
        );
      },
    );
  }
}
