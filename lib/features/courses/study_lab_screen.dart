import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'study_lab/concept_map_screen.dart';
import 'study_lab/flashcards_screen.dart';
import 'study_lab/lab_api.dart';
import 'study_lab/lab_chat_screen.dart';
import 'study_lab/lab_models.dart';
import 'study_lab/lab_oneshot_screen.dart';
import 'study_lab/lab_widgets.dart';

/// AI Study Lab ka hub: har tool ka apna card, tap karo to uska apna screen.
/// Backend: POST /ai/lab (aur /ai/lab/stream). Tools ki list: study_lab/lab_models.dart
class StudyLabScreen extends StatefulWidget {
  final String courseSlug;
  final String courseTitle;
  const StudyLabScreen({
    super.key,
    required this.courseSlug,
    this.courseTitle = '',
  });

  @override
  State<StudyLabScreen> createState() => _StudyLabScreenState();
}

class _StudyLabScreenState extends State<StudyLabScreen> {
  @override
  void initState() {
    super.initState();
    LabPrefs.load();
  }

  void _open(LabMode m) {
    final Widget page;
    switch (m.kind) {
      case LabKind.chat:
        page = LabChatScreen(slug: widget.courseSlug, mode: m);
        break;
      case LabKind.oneShot:
        page = LabOneShotScreen(
            slug: widget.courseSlug, courseTitle: widget.courseTitle, mode: m);
        break;
      case LabKind.flashcards:
        page = FlashcardsScreen(slug: widget.courseSlug, mode: m);
        break;
      case LabKind.map:
        page = ConceptMapScreen(
            slug: widget.courseSlug, courseTitle: widget.courseTitle, mode: m);
        break;
    }
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                    .animate(curved),
            child: child,
          ),
        );
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tutor = labModes['tutor']!;
    var n = 1; // stagger ke liye card number
    final children = <Widget>[
      FadeSlideIn(index: 0, child: _featured(tutor)),
    ];

    for (final section in labSections) {
      final title = section.title;
      final keys = section.keys;
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(title.toUpperCase(),
            style: TextStyle(
                fontSize: 12.5,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w800,
                color: AppColors.textGrey)),
      ));
      for (var i = 0; i < keys.length; i += 2) {
        final a = labModes[keys[i]]!;
        final b = i + 1 < keys.length ? labModes[keys[i + 1]] : null;
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: b == null
              ? FadeSlideIn(index: n++, child: _wide(a))
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                          child: FadeSlideIn(index: n++, child: _square(a))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: FadeSlideIn(index: n++, child: _square(b))),
                    ],
                  ),
                ),
        ));
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _hero(context),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- hero ----------------

  Widget _hero(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(6, top + 6, 16, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2B7BFF), Color(0xFF6A4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            top: 30,
            child: Icon(Icons.auto_awesome_rounded,
                size: 120, color: Colors.white.withAlpha(24)),
          ),
          Positioned(
            right: 70,
            top: 96,
            child: Icon(Icons.auto_awesome_rounded,
                size: 34, color: Colors.white.withAlpha(46)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  const UrduToggle(light: true),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('POWERED BY AI',
                          style: TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                    const SizedBox(height: 10),
                    const Text('AI Study Lab',
                        style: TextStyle(
                            fontSize: 30,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                      widget.courseTitle.isEmpty
                          ? 'Learn smarter with 10 AI tools'
                          : widget.courseTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          color: Colors.white.withAlpha(225)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- cards ----------------

  BoxDecoration _deco(Color color) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.softBlue, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(26),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      );

  Widget _iconBox(LabMode m, {double size = 46}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [m.color.withAlpha(64), m.color.withAlpha(24)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
        child: Icon(m.icon, color: m.color, size: size * 0.52),
      );

  Widget _featured(LabMode m) {
    return PressScale(
      onTap: () => _open(m),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: m.color.withAlpha(120), width: 1.6),
          boxShadow: [
            BoxShadow(
              color: m.color.withAlpha(46),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            _iconBox(m, size: 60),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ask the ${m.title}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy)),
                  const SizedBox(height: 4),
                  Text(m.tagline,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: AppColors.textGrey)),
                ],
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: m.color, shape: BoxShape.circle),
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _square(LabMode m) {
    return PressScale(
      onTap: () => _open(m),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _deco(m.color),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _iconBox(m),
            const SizedBox(height: 14),
            Text(m.title,
                style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy)),
            const SizedBox(height: 4),
            Text(m.tagline,
                style: TextStyle(
                    fontSize: 13, height: 1.3, color: AppColors.textGrey)),
          ],
        ),
      ),
    );
  }

  Widget _wide(LabMode m) {
    return PressScale(
      onTap: () => _open(m),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _deco(m.color),
        child: Row(
          children: [
            _iconBox(m),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.title,
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy)),
                  const SizedBox(height: 3),
                  Text(m.tagline,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: AppColors.textGrey)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: m.color),
          ],
        ),
      ),
    );
  }
}
