import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import 'data/leaderboard_api.dart';

/// Backend: GET /progress/leaderboard
/// Top 3 podium par, baaki list mein. Apni rank neeche alag bar mein.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

const _gold = Color(0xFFFFC53D);
const _silver = Color(0xFFB8C2D6);
const _bronze = Color(0xFFE08A4B);

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<List<Map<String, dynamic>>> _future = LeaderboardApi.fetch();
  final _scroll = ScrollController();
  final _meKey = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ApiClient.instance.clearCache();
    setState(() {
      _future = LeaderboardApi.fetch();
    });
    try {
      await _future;
    } catch (_) {/* FutureBuilder error dikhata hai */}
  }

  void _jumpToMe() {
    final ctx = _meKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: .4);
    } else {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          final waiting = snap.connectionState != ConnectionState.done;
          final rows = snap.data ?? const <Map<String, dynamic>>[];
          final summary = (waiting || snap.hasError)
              ? null
              : RankSummary.from(rows);
          return Column(
            children: [
              _header(context, summary),
              Expanded(
                child: waiting
                    ? const _LoadingView()
                    : snap.hasError
                        ? _Message(
                            icon: Icons.cloud_off_rounded,
                            text: '${snap.error}',
                            action: 'Try again',
                            onTap: _refresh,
                          )
                        : rows.isEmpty
                            ? _Message(
                                icon: Icons.emoji_events_outlined,
                                text:
                                    'No ranking yet. Earn points to get on the board!',
                                action: 'Refresh',
                                onTap: _refresh,
                              )
                            : _board(rows),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, RankSummary? s) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          8, MediaQuery.of(context).padding.top + 6, 8, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A3FA8), AppColors.primary, Color(0xFF3B8CFF)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
              ),
              const Expanded(
                child: Text(
                  'Leaderboard',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ],
          ),
          if (s != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: _HeroRank(s: s, onTap: _jumpToMe),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text(
                'Learn every day to climb the ranks',
                style: TextStyle(
                    color: Colors.white.withAlpha(210), fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }

  Widget _board(List<Map<String, dynamic>> rows) {
    final top = rows.take(3).toList();
    final rest = rows.skip(3).toList();
    final leader = (rows.first['total_points'] as num?)?.toInt() ?? 0;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          _Podium(top: top),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'EVERYONE ELSE',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textGrey,
                ),
              ),
            ),
          ],
          for (var i = 0; i < rest.length; i++)
            _Appear(
              delay: 50 * (i > 8 ? 8 : i),
              child: _RankTile(
                key: rest[i]['is_me'] == true ? _meKey : null,
                row: rest[i],
                leaderPoints: leader,
              ),
            ),
        ],
      ),
    );
  }
}

/// Header ke andar "meri position" panel.
class _HeroRank extends StatelessWidget {
  final RankSummary s;
  final VoidCallback onTap;
  const _HeroRank({required this.s, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(34),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withAlpha(60)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: s.rank.toDouble()),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text(
                      '#${v.round()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your rank',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'of ${s.totalText} students',
                          style: TextStyle(
                              color: Colors.white.withAlpha(215),
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _fmt(s.points),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text('points',
                          style: TextStyle(
                              color: Colors.white.withAlpha(215),
                              fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: s.progressToNext),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    backgroundColor: Colors.white.withAlpha(40),
                    valueColor:
                        const AlwaysStoppedAnimation(Color(0xFFFFC53D)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  s.pointsToNext == null
                      ? "You're at the top. Keep your streak going!"
                      : '${s.pointsToNext} pts to reach #${s.nextRank}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(235),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- helpers

String _name(Map<String, dynamic> r) =>
    ('${r['full_name'] ?? ''}').trim().isEmpty ? 'Learner' : '${r['full_name']}'.trim();

String _initial(Map<String, dynamic> r) => _name(r)[0].toUpperCase();

String _fmt(int n) {
  final s = '$n';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String _pts(Map<String, dynamic> r) =>
    _fmt((r['total_points'] as num?)?.toInt() ?? 0);

int _streak(Map<String, dynamic> r) =>
    (r['current_streak'] as num?)?.toInt() ?? 0;

/// Neeche se halka sa upar aate hue dikhna.
class _Appear extends StatelessWidget {
  final Widget child;
  final int delay;
  const _Appear({required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
      ),
      child: child,
    );
  }
}

class _Avatar extends StatelessWidget {
  final Map<String, dynamic> row;
  final double size;
  final Color ring;
  const _Avatar({required this.row, required this.size, required this.ring});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [ring, ring.withAlpha(120)]),
        boxShadow: [
          BoxShadow(color: ring.withAlpha(90), blurRadius: 16, spreadRadius: 1)
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
        ),
        alignment: Alignment.center,
        child: Text(
          _initial(row),
          style: TextStyle(
            fontSize: size * .38,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ podium

class _Podium extends StatelessWidget {
  final List<Map<String, dynamic>> top;
  const _Podium({required this.top});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic>? at(int i) => i < top.length ? top[i] : null;
    // Order: 2nd, 1st, 3rd
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
            child: _Appear(
                delay: 120,
                child: _PodiumSlot(
                    row: at(1), place: 2, color: _silver, height: 92))),
        Expanded(
            child: _Appear(
                child: _PodiumSlot(
                    row: at(0), place: 1, color: _gold, height: 124))),
        Expanded(
            child: _Appear(
                delay: 220,
                child: _PodiumSlot(
                    row: at(2), place: 3, color: _bronze, height: 72))),
      ],
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final Map<String, dynamic>? row;
  final int place;
  final Color color;
  final double height;

  const _PodiumSlot({
    required this.row,
    required this.place,
    required this.color,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final r = row;
    final first = place == 1;
    final isMe = r != null && r['is_me'] == true;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (r != null) ...[
          if (first)
            const Icon(Icons.workspace_premium_rounded, color: _gold, size: 28)
          else
            const SizedBox(height: 28),
          _Avatar(row: r, size: first ? 76 : 62, ring: color),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              isMe ? '${_name(r)} (You)' : _name(r),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_pts(r)} pts',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 8),
        ] else
          SizedBox(height: first ? 150 : 120),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: height),
          duration: Duration(milliseconds: 700 + place * 120),
          curve: Curves.easeOutBack,
          builder: (_, h, child) => Container(
            height: h < 0 ? 0 : h,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 10),
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color.withAlpha(230), color.withAlpha(70)],
              ),
            ),
            child: child,
          ),
          child: Text(
            '$place',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------------- rows

class _RankTile extends StatelessWidget {
  final Map<String, dynamic> row;
  final int leaderPoints;
  const _RankTile({super.key, required this.row, required this.leaderPoints});

  @override
  Widget build(BuildContext context) {
    final me = row['is_me'] == true;
    final streak = _streak(row);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: me ? AppColors.softBlue2 : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: me ? AppColors.primary : AppColors.softBlue,
          width: me ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(me ? 30 : 12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${row['rank']}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textGrey,
              ),
            ),
          ),
          const SizedBox(width: 6),
          _Avatar(row: row, size: 44, ring: AppColors.primaryLight),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  me ? '${_name(row)} (You)' : _name(row),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded,
                        size: 16,
                        color: streak > 0
                            ? const Color(0xFFFF7A1A)
                            : AppColors.textGrey),
                    const SizedBox(width: 3),
                    Text(
                      '$streak day streak',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: leaderPoints <= 0
                        ? 0
                        : (((row['total_points'] as num?)?.toInt() ?? 0) /
                                leaderPoints)
                            .clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: AppColors.softBlue,
                    valueColor: AlwaysStoppedAnimation(
                        me ? AppColors.primary : AppColors.primaryLight),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _pts(row),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Text('pts',
                  style:
                      TextStyle(fontSize: 11.5, color: AppColors.textGrey)),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ loading / error

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    Widget bar(double h, {double? w}) => Container(
          height: h,
          width: w,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(14),
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: bar(110)),
            const SizedBox(width: 8),
            Expanded(child: bar(150)),
            const SizedBox(width: 8),
            Expanded(child: bar(90)),
          ],
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < 5; i++) ...[
          bar(68),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;
  const _Message({
    required this.icon,
    required this.text,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.textGrey),
            const SizedBox(height: 14),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, height: 1.45, color: AppColors.textGrey),
            ),
            const SizedBox(height: 18),
            FilledButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
