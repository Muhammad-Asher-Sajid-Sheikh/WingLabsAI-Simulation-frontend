import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/floating_book_illustration.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import 'widgets/profile_common.dart';

/// About screen. Version / date / features sirf yahan likhe hain.
const String kAppVersion = '1.0.0';
const String kLastUpdated = 'Dec 2026';

class _Feature {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Feature(this.icon, this.title, this.subtitle);
}

const List<_Feature> _features = [
  _Feature(Icons.flight_takeoff_rounded, 'AI Simulation', 'Fly and get scored'),
  _Feature(Icons.record_voice_over_rounded, 'Reverse Teacher', 'You teach the AI'),
  _Feature(Icons.science_rounded, 'AI Study Lab', 'Debate, maps & cards'),
  _Feature(Icons.rocket_launch_rounded, 'Project Lab', 'Build real projects'),
  _Feature(Icons.extension_rounded, 'Daily Puzzle', 'A new one every day'),
  _Feature(Icons.menu_book_rounded, 'AI Notes', 'W3Schools-style lessons'),
  _Feature(Icons.quiz_rounded, 'AI Quizzes', 'Fresh MCQs every test'),
  _Feature(Icons.lightbulb_rounded, 'Explain Smart', 'Analogy & examples'),
  _Feature(Icons.smart_toy_rounded, 'AI Assistant', 'Ask doubts anytime'),
  _Feature(Icons.event_note_rounded, 'Study Planner', 'Plan tasks by day'),
  _Feature(Icons.timer_rounded, 'Focus Timer', 'Stay on track'),
  _Feature(Icons.local_fire_department_rounded, 'Streaks', 'Learn every day'),
  _Feature(Icons.stars_rounded, 'Points & Levels', 'Harder as you grow'),
  _Feature(Icons.emoji_events_rounded, 'Achievements', 'Unlock badges'),
  _Feature(Icons.workspace_premium_rounded, 'Certificates', 'On course finish'),
  _Feature(Icons.dark_mode_rounded, 'Dark Mode', 'Light, Dark or Auto'),
  _Feature(Icons.notifications_active_rounded, 'Smart Reminders', 'Never miss a study'),
];

class _Step {
  final String title;
  final String body;
  const _Step(this.title, this.body);
}

const List<_Step> _steps = [
  _Step('Pick a course', 'Choose what you want to learn from Home.'),
  _Step('Learn with AI', 'Read clear notes and ask the AI when stuck.'),
  _Step('Test yourself', 'Take AI quizzes that match your level.'),
  _Step('Earn rewards', 'Collect points, badges and certificates.'),
];

const List<String> _comingSoon = [
  'Offline notes',
  'Study groups',
  'Voice assistant',
  'Leaderboards',
];

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var i = 0;
    return SubPageScaffold(
      title: 'About ${AppStrings.appName}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FadeSlideIn(index: i++, child: _hero()),
          const SizedBox(height: 16),
          FadeSlideIn(
            index: i++,
            child: _textCard(
              Icons.flag_rounded,
              'Our Mission',
              'Our mission is to help students learn better, study smarter '
                  'and reach their goals with confidence, using the power of AI.',
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(index: i++, child: _featuresCard()),
          const SizedBox(height: 16),
          FadeSlideIn(index: i++, child: _howItWorks()),
          const SizedBox(height: 16),
          FadeSlideIn(
            index: i++,
            child: _textCard(
              Icons.rocket_launch_rounded,
              'About the App',
              '${AppStrings.appName} is a learning platform built to make '
                  'studying simple: clear notes, smart quizzes, daily streaks '
                  'and rewards that keep you coming back.',
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(index: i++, child: _comingSoonCard()),
          const SizedBox(height: 16),
          FadeSlideIn(index: i++, child: _infoRow()),
          const SizedBox(height: 16),
          FadeSlideIn(index: i++, child: _thanks()),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
      decoration: cardDeco().copyWith(borderRadius: BorderRadius.circular(28)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WingNameRow(),
                const SizedBox(height: 10),
                Text(AppStrings.tagline,
                    style: TextStyle(
                        fontSize: 15, height: 1.4, color: AppColors.textGrey)),
                const SizedBox(height: 12),
                const TileBadge('Version $kAppVersion'),
              ],
            ),
          ),
          const FloatingBookIllustration(size: 120),
        ],
      ),
    );
  }

  Widget _textCard(IconData icon, String title, String body) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(icon),
              const SizedBox(width: 12),
              Text(title, style: headingStyle(size: 17.5)),
            ],
          ),
          const SizedBox(height: 12),
          Text(body,
              style: TextStyle(
                  fontSize: 14.5, height: 1.55, color: AppColors.textGrey)),
        ],
      ),
    );
  }

  Widget _featuresCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.star_rounded),
              const SizedBox(width: 12),
              Text('Key Features', style: headingStyle(size: 17.5)),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final f in _features)
                  SizedBox(
                    width: w,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue2,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(f.icon, color: AppColors.primary, size: 24),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.navy)),
                                Text(f.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        height: 1.25,
                                        color: AppColors.textGrey)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _howItWorks() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.route_rounded),
              const SizedBox(width: 12),
              Text('How it works', style: headingStyle(size: 17.5)),
            ],
          ),
          const SizedBox(height: 16),
          for (var k = 0; k < _steps.length; k++)
            Padding(
              padding: EdgeInsets.only(bottom: k == _steps.length - 1 ? 0 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.brandGradient),
                    child: Text('${k + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_steps[k].title,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy)),
                        const SizedBox(height: 2),
                        Text(_steps[k].body,
                            style: TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _comingSoonCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.upcoming_rounded),
              const SizedBox(width: 12),
              Text('Coming soon', style: headingStyle(size: 17.5)),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _comingSoon)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.softBlue2,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.softBlue),
                  ),
                  child: Text(c,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow() {
    Widget cell(IconData icon, String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: cardDeco(),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textGrey)),
              const SizedBox(height: 2),
              Text(value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy)),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        cell(Icons.rocket_launch_outlined, 'Version', kAppVersion),
        const SizedBox(width: 10),
        cell(Icons.calendar_today_rounded, 'Last Updated', kLastUpdated),
        const SizedBox(width: 10),
        cell(Icons.devices_rounded, 'Platform', 'Android & iOS'),
      ],
    );
  }

  Widget _thanks() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        'Built with ♥ by the ${AppStrings.appName} team.\n'
        'Thank you for being part of it!',
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 14, height: 1.5, color: AppColors.primary,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// "WingLabs" naam (do rang mein), Poppins mein.
class WingNameRow extends StatelessWidget {
  const WingNameRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(
            text: AppStrings.nameFirst,
            style: headingStyle(size: 30, weight: FontWeight.w800)),
        TextSpan(
            text: AppStrings.nameSecond,
            style: headingStyle(
                size: 30,
                weight: FontWeight.w800,
                color: AppColors.primaryLight)),
      ]),
    );
  }
}
