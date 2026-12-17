import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'home_common.dart';
import 'home_interactive.dart';

/// Home ke unique features ke tiles.
class ExploreGrid extends StatelessWidget {
  final VoidCallback onSimulation, onReverse, onProjects, onBadges;
  const ExploreGrid({
    super.key,
    required this.onSimulation,
    required this.onReverse,
    required this.onProjects,
    required this.onBadges,
  });

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String sub, Color a, Color b,
            VoidCallback onTap) =>
        Expanded(
          child: Pressable(
            onTap: onTap,
            child: Container(
              height: 132,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [a, b]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Colors.white, size: 30),
                  const Spacer(),
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800)),
                  Text(sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Explore'),
        const SizedBox(height: 12),
        Row(children: [
          tile(Icons.flight_takeoff_rounded, 'AI Simulation', 'See your flight scores',
              const Color(0xFF0F5BD8), const Color(0xFF2B7BFF), onSimulation),
          const SizedBox(width: 12),
          tile(Icons.record_voice_over_rounded, 'Reverse Teacher', 'Teach the AI a topic',
              const Color(0xFF5B34C9), const Color(0xFF8A5CF6), onReverse),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          tile(Icons.rocket_launch_rounded, 'Project Lab', 'Practice by building',
              const Color(0xFF0B7A6B), const Color(0xFF12A38E), onProjects),
          const SizedBox(width: 12),
          tile(Icons.military_tech_rounded, 'Badges', 'See what to unlock next',
              const Color(0xFFA85A00), const Color(0xFFD97E12), onBadges),
        ]),
      ],
    );
  }
}

/// Tap karne par agla aerodynamics fact.
class FactCard extends StatefulWidget {
  const FactCard({super.key});
  @override
  State<FactCard> createState() => _FactCardState();
}

class _FactCardState extends State<FactCard> {
  static const _facts = [
    'Lift grows with the square of airspeed: double the speed gives about four times the lift.',
    'A wing stalls when its angle of attack is too high, and this can happen at any speed.',
    'Winglets reduce the strength of wingtip vortices, which lowers induced drag.',
    'The speed of sound in air depends mainly on temperature.',
    'Swept wings delay the drag rise that appears near the speed of sound.',
  ];
  int _i = DateTime.now().day % _facts.length;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => setState(() => _i = (_i + 1) % _facts.length),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: cardDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Did you know?', style: headingStyle(size: 17)),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(_facts[_i],
                  key: ValueKey(_i),
                  style: TextStyle(
                      fontSize: 14.5, height: 1.45, color: AppColors.textGrey)),
            ),
            const SizedBox(height: 8),
            const Text('Tap for another fact',
                style: TextStyle(fontSize: 12, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
