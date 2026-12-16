import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';

/// Backend: GET /quiz/history aur GET /simulation/me (Unity flight simulator).
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Activity'),
          bottom: const TabBar(tabs: [Tab(text: 'Quizzes'), Tab(text: 'Simulator')]),
        ),
        body: const TabBarView(
          children: [
            _RemoteList(load: _quizzes, empty: 'No quizzes yet.'),
            _RemoteList(load: _flights, empty: 'No simulator flights yet.'),
          ],
        ),
      ),
    );
  }
}

String _date(Object? iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  return d == null ? '' : '${d.day}/${d.month}/${d.year}';
}

Future<List<Widget>> _quizzes() async {
  final r = await Future.wait<dynamic>([
    ApiClient.instance.get('/quiz/history'),
    ApiClient.instance.get('/progress/summary'),
  ]);
  final titles = {
    for (final c in (r[1]['courses'] as List)) c['course_id']: '${c['title']}',
  };
  return [
    for (final q in (r[0] as List))
      ListTile(
        leading: const Icon(Icons.quiz_rounded),
        title: Text(titles[q['course_id']] ?? 'Quiz'),
        subtitle: Text('${_date(q['created_at'])}  •  Level ${q['difficulty']}'),
        trailing: Text(q['submitted'] == true
            ? '${q['score']}/${q['total']}'
            : 'Not submitted'),
      ),
  ];
}

Future<List<Widget>> _flights() async {
  final r = await ApiClient.instance.get('/simulation/me') as Map<String, dynamic>;
  final scores = r['scores'] as List;
  final results = r['results'] as List;
  return [
    if (r['best_score'] != null)
      ListTile(
        leading: const Icon(Icons.emoji_events_rounded),
        title: const Text('Best score'),
        trailing: Text('${r['best_score']}'),
      ),
    for (final x in results)
      ListTile(
        leading: const Icon(Icons.flight_rounded),
        title: Text('${x['notes']}'),
        subtitle: Text(_date(x['created_at'])),
        trailing: Text('${x['score']}'),
      ),
    for (final x in scores)
      ListTile(
        leading: const Icon(Icons.flight_takeoff_rounded),
        title: const Text('Flight score'),
        subtitle: Text(_date(x['created_at'])),
        trailing: Text('${x['score']}'),
      ),
  ];
}

class _RemoteList extends StatefulWidget {
  final Future<List<Widget>> Function() load;
  final String empty;
  const _RemoteList({required this.load, required this.empty});

  @override
  State<_RemoteList> createState() => _RemoteListState();
}

class _RemoteListState extends State<_RemoteList> {
  late Future<List<Widget>> _future = widget.load();

  Future<void> _refresh() async {
    ApiClient.instance.clearCache();
    setState(() {
      _future = widget.load();
    });
    try {
      await _future;
    } catch (_) {/* FutureBuilder error dikhata hai */}
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Widget>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snap.data ?? const <Widget>[];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (snap.hasError)
                ListTile(
                    title: Text('${snap.error}\nNeeche kheench kar dobara try karein.'))
              else if (rows.isEmpty)
                ListTile(title: Text(widget.empty)),
              ...rows,
            ],
          );
        },
      ),
    );
  }
}
