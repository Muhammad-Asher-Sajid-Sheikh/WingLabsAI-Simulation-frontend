import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';

/// Backend: GET /progress/leaderboard
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<dynamic> _future = _load();

  Future<dynamic> _load() => ApiClient.instance
      .get('/progress/leaderboard', query: {'limit': '20'});

  Future<void> _refresh() async {
    ApiClient.instance.clearCache();
    setState(() {
      _future = _load();
    });
    try {
      await _future;
    } catch (_) {/* FutureBuilder error dikhata hai */}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<dynamic>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snap.data is List ? snap.data as List : const [];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (snap.hasError || rows.isEmpty)
                  ListTile(
                    title: Text(snap.hasError
                        ? '${snap.error}\nNeeche kheench kar dobara try karein.'
                        : 'Abhi koi ranking nahi hai.'),
                  ),
                for (final r in rows)
                  ListTile(
                    selected: r['is_me'] == true,
                    leading: CircleAvatar(child: Text('${r['rank']}')),
                    title: Text('${r['full_name']}'),
                    subtitle: Text('Streak: ${r['current_streak']}'),
                    trailing: Text('${r['total_points']} pts'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
