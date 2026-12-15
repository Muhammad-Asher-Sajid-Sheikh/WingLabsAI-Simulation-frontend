import 'package:flutter/material.dart';

class OnboardFeature {
  final IconData icon;
  final String title;
  final String subtitle;
  const OnboardFeature(this.icon, this.title, this.subtitle);
}

class OnboardPageData {
  final String titleStart; // normal dark text
  final String titleHighlight; // blue text
  final String titleEnd; // normal dark text
  final String description;
  final IconData centerIcon;
  final List<IconData> floatingIcons; // exactly 3
  final List<OnboardFeature> features; // exactly 4

  const OnboardPageData({
    required this.titleStart,
    required this.titleHighlight,
    required this.titleEnd,
    required this.description,
    required this.centerIcon,
    required this.floatingIcons,
    required this.features,
  });
}

/// Onboarding ka saara content yahan hai. Text badalna ho to sirf yahan.
const List<OnboardPageData> onboardPages = [
  OnboardPageData(
    titleStart: 'Your ',
    titleHighlight: 'AI-Powered',
    titleEnd: '\nLearning Companion',
    description:
        'Take notes, generate quizzes, track progress and achieve more — all in one place.',
    centerIcon: Icons.laptop_mac_rounded,
    floatingIcons: [
      Icons.play_circle_fill_rounded,
      Icons.lightbulb_rounded,
      Icons.checklist_rounded,
    ],
    features: [
      OnboardFeature(Icons.auto_awesome_rounded, 'AI Notes', 'Learn with smart notes'),
      OnboardFeature(Icons.fact_check_rounded, 'Smart Quizzes', 'Get fresh MCQs'),
      OnboardFeature(Icons.emoji_events_rounded, 'Earn Points', 'Build your streak'),
      OnboardFeature(Icons.workspace_premium_rounded, 'Get Certified', 'Show your skills'),
    ],
  ),
  OnboardPageData(
    titleStart: 'Learn with ',
    titleHighlight: 'Smart AI',
    titleEnd: '\nQuizzes & Help',
    description:
        'Fresh MCQs every time that get harder as you grow. Highlight any line for instant help.',
    centerIcon: Icons.quiz_rounded,
    floatingIcons: [
      Icons.psychology_rounded,
      Icons.check_circle_rounded,
      Icons.trending_up_rounded,
    ],
    features: [
      OnboardFeature(Icons.autorenew_rounded, 'Fresh MCQs', 'Never repeated'),
      OnboardFeature(Icons.speed_rounded, 'Adaptive Level', 'Grows with you'),
      OnboardFeature(Icons.tips_and_updates_rounded, 'Explain It', 'With analogies'),
      OnboardFeature(Icons.bolt_rounded, 'Quick Quiz', 'From any text'),
    ],
  ),
  OnboardPageData(
    titleStart: 'Stay ',
    titleHighlight: 'Consistent',
    titleEnd: ',\nGet Rewarded',
    description:
        'Build daily streaks, earn points on every page and get certified when you finish.',
    centerIcon: Icons.emoji_events_rounded,
    floatingIcons: [
      Icons.local_fire_department_rounded,
      Icons.workspace_premium_rounded,
      Icons.star_rounded,
    ],
    features: [
      OnboardFeature(Icons.local_fire_department_rounded, 'Daily Streak', 'Never break it'),
      OnboardFeature(Icons.stars_rounded, 'Earn Points', 'Read and collect'),
      OnboardFeature(Icons.card_membership_rounded, 'Certificate', 'With your name'),
      OnboardFeature(Icons.rocket_launch_rounded, 'Projects', 'Real practice'),
    ],
  ),
];
