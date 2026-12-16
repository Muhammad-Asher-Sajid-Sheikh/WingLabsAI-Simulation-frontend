import 'package:flutter/material.dart';

/// Study Lab ke 10 tools. Naya tool jodna ho to yahan ek entry add karo
/// (aur backend ke TASKS mein same `key`).
enum LabKind { chat, oneShot, flashcards, map }

class LabMode {
  final String key; // backend ka mode
  final String title;
  final String tagline; // hub card par ek line
  final String intro; // chat ke khali screen par
  final String hint; // input box ka hint
  final IconData icon;
  final Color color;
  final LabKind kind;
  final bool autoStart; // screen khulte hi AI khud shuru kare
  final int inputLines; // input box ki max lines
  final List<String> starters; // tap karke bhejne wale suggestions

  const LabMode({
    required this.key,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.color,
    required this.kind,
    this.intro = '',
    this.hint = 'Type here...',
    this.autoStart = false,
    this.inputLines = 5,
    this.starters = const [],
  });
}

const Map<String, LabMode> labModes = {
  'tutor': LabMode(
    key: 'tutor',
    title: 'AI Tutor',
    tagline: 'Ask anything about this course',
    intro: 'Ask me anything about this course. I explain step by step, with examples.',
    hint: 'Ask your question...',
    icon: Icons.school_rounded,
    color: Color(0xFF2B7BFF),
    kind: LabKind.chat,
    starters: [
      'Explain the main idea of this course simply',
      'Give me a real-life example',
      'What should I learn first?',
    ],
  ),
  'roadmap': LabMode(
    key: 'roadmap',
    title: 'Learning Path',
    tagline: 'Your personal step-by-step plan',
    intro:
        'I look at your finished lessons and quiz mistakes, then build a plan just for you.',
    icon: Icons.route_rounded,
    color: Color(0xFF7C5CFF),
    kind: LabKind.oneShot,
  ),
  'map': LabMode(
    key: 'map',
    title: 'Concept Map',
    tagline: 'See the whole topic on one page',
    intro: 'Big ideas and the small points inside them. Tap any point to understand it.',
    hint: 'Focus on a topic (optional)',
    icon: Icons.account_tree_rounded,
    color: Color(0xFF00A99D),
    kind: LabKind.map,
  ),
  'flashcards': LabMode(
    key: 'flashcards',
    title: 'Flashcards',
    tagline: 'Flip, swipe and remember',
    intro: 'Quick cards made from your lessons.',
    icon: Icons.style_rounded,
    color: Color(0xFFFF8A1F),
    kind: LabKind.flashcards,
  ),
  'case': LabMode(
    key: 'case',
    title: 'Real-World Case',
    tagline: 'Make a decision like a pro',
    intro: 'A real situation, one decision. I will tell you how you did.',
    hint: 'Type your decision, or tap A / B / C',
    icon: Icons.work_rounded,
    color: Color(0xFFE8479B),
    kind: LabKind.chat,
    autoStart: true,
  ),
  'debate': LabMode(
    key: 'debate',
    title: 'Debate Room',
    tagline: 'Defend your point of view',
    intro: 'Give me a topic or your opinion. I will argue the other side.',
    hint: 'Your topic or argument...',
    icon: Icons.forum_rounded,
    color: Color(0xFFE5484D),
    kind: LabKind.chat,
    starters: [
      'Theory matters more than practice',
      'Beginners should start with projects, not theory',
      'Exams are a good way to measure learning',
    ],
  ),
  'teachback': LabMode(
    key: 'teachback',
    title: 'Teach-Back',
    tagline: 'Explain it, get a score out of 10',
    intro:
        'Explain a topic in your own words. I score your understanding and show what is missing.',
    hint: 'Explain a topic in your own words...',
    icon: Icons.record_voice_over_rounded,
    color: Color(0xFF1FA971),
    kind: LabKind.chat,
    inputLines: 8,
  ),
  'reverse': LabMode(
    key: 'reverse',
    title: 'Reverse Teacher',
    tagline: 'You teach, AI asks questions',
    intro:
        'Teaching is the best way to learn. Teach me a topic, I will ask curious questions.',
    hint: 'Teach me something...',
    icon: Icons.psychology_alt_rounded,
    color: Color(0xFF5B6CFF),
    kind: LabKind.chat,
    starters: [
      'Let me teach you the basics of this course',
      'I will explain the hardest lesson to you',
    ],
  ),
  'weakness': LabMode(
    key: 'weakness',
    title: 'Weakness Detector',
    tagline: 'Find what to revise next',
    intro: 'I check your wrong quiz answers and tell you exactly what to revise.',
    icon: Icons.radar_rounded,
    color: Color(0xFFF59E0B),
    kind: LabKind.oneShot,
  ),
  'notes': LabMode(
    key: 'notes',
    title: 'Ask Your Notes',
    tagline: 'Paste notes, get feedback',
    intro: 'Paste your own notes. I find mistakes, missing ideas and give suggestions.',
    hint: 'Paste your notes here...',
    icon: Icons.sticky_note_2_rounded,
    color: Color(0xFF0EA5E9),
    kind: LabKind.chat,
    inputLines: 10,
  ),
};

/// Hub ka ek section (title + uske modes).
class LabSection {
  final String title;
  final List<String> keys;
  const LabSection(this.title, this.keys);
}

/// Hub ke sections.
const List<LabSection> labSections = [
  LabSection('Learn', ['roadmap', 'map', 'notes']),
  LabSection('Practice', ['flashcards', 'case', 'debate']),
  LabSection('Check yourself', ['teachback', 'reverse', 'weakness']),
];
