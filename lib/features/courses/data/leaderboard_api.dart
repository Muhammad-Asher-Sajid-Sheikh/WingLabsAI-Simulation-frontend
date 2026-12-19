import '../../../core/api/api_client.dart';

/// Leaderboard ka data aur apni rank ka hisaab (home card + leaderboard screen dono use karte hain).
/// Backend: GET /progress/leaderboard (limit max 100).
class LeaderboardApi {
  LeaderboardApi._();

  static const int limit = 100;

  static Future<List<Map<String, dynamic>>> fetch() async {
    final r = await ApiClient.instance
        .get('/progress/leaderboard', query: {'limit': '$limit'});
    if (r is! List) return const [];
    return r
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}

/// Meri position: rank, kitne students, agli rank tak kitne points.
class RankSummary {
  final int rank;
  final int total;
  final bool totalIsMinimum; // true = "100+" (list limit tak pahunch gayi)
  final int points;
  final int? pointsToNext; // null = main number 1 hoon
  final int? nextRank;
  final List<Map<String, dynamic>> top;

  const RankSummary({
    required this.rank,
    required this.total,
    required this.totalIsMinimum,
    required this.points,
    required this.pointsToNext,
    required this.nextRank,
    required this.top,
  });

  String get totalText => totalIsMinimum ? '$total+' : '$total';

  /// Agli rank ki taraf kitna rasta tay hua (0..1).
  double get progressToNext {
    final gap = pointsToNext;
    if (gap == null) return 1;
    final denom = points + gap;
    return denom <= 0 ? 0 : (points / denom).clamp(0.0, 1.0);
  }

  static RankSummary? from(List<Map<String, dynamic>> rows) {
    final i = rows.indexWhere((r) => r['is_me'] == true);
    if (i < 0) return null;
    final me = rows[i];
    final pts = (me['total_points'] as num?)?.toInt() ?? 0;
    int? gap;
    int? next;
    if (i > 0) {
      final above = (rows[i - 1]['total_points'] as num?)?.toInt() ?? pts;
      gap = (above - pts) + 1; // tie todne ke liye +1
      if (gap < 1) gap = 1;
      next = (rows[i - 1]['rank'] as num?)?.toInt() ?? i;
    }
    return RankSummary(
      rank: (me['rank'] as num?)?.toInt() ?? i + 1,
      total: rows.length,
      totalIsMinimum: rows.length >= LeaderboardApi.limit,
      points: pts,
      pointsToNext: gap,
      nextRank: next,
      top: rows.take(3).toList(),
    );
  }
}
