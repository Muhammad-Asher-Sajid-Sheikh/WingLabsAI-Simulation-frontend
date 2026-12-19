import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../courses/data/leaderboard_api.dart';
import '../../courses/leaderboard_screen.dart';

/// Home par "Your rank" card: sab students mein meri position.
/// Tap karne par poora Leaderboard khulta hai.
/// Data na aaye (offline / login nahi) to card chupa rehta hai, home kharab nahi hota.
class RankHomeCard extends StatefulWidget {
  const RankHomeCard({super.key});

  @override
  State<RankHomeCard> createState() => _RankHomeCardState();
}

class _RankHomeCardState extends State<RankHomeCard> {
  RankSummary? _s;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await LeaderboardApi.fetch();
      if (!mounted) return;
      setState(() {
        _s = RankSummary.from(rows);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LeaderboardScreen()));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        height: 112,
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(24),
        ),
      );
    }
    final s = _s;
    if (s == null) return const SizedBox.shrink();

    final top = s.rank == 1;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: _open,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A3FA8), AppColors.primary, Color(0xFF3B8CFF)],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(70),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(36),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          top
                              ? Icons.workspace_premium_rounded
                              : Icons.emoji_events_rounded,
                          color: const Color(0xFFFFC53D),
                          size: 26,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '#${s.rank}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.5,
                          ),
                        ),
                      ],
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
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'out of ${s.totalText} students  •  ${s.points} pts',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withAlpha(215),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.white.withAlpha(230), size: 28),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: s.progressToNext,
                  minHeight: 8,
                  backgroundColor: Colors.white.withAlpha(40),
                  valueColor:
                      const AlwaysStoppedAnimation(Color(0xFFFFC53D)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.pointsToNext == null
                    ? "You're at the top. Keep your streak going!"
                    : '${s.pointsToNext} pts to reach #${s.nextRank}',
                style: TextStyle(
                  color: Colors.white.withAlpha(230),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
