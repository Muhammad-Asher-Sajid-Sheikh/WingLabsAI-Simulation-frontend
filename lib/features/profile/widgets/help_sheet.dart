import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voice_input.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_interactive.dart';
import '../profile_options.dart';
import 'profile_common.dart';

/// Help & Support: search + categories + FAQs + contact + problem report.
/// FAQs badalne ho to sirf _faqs list badlo.
Future<void> showHelpSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _HelpSheet(),
  );
}

class _Faq {
  final String category;
  final String q;
  final String a;
  const _Faq(this.category, this.q, this.a);
}

const List<String> _categories = [
  'All',
  'Getting started',
  'Points & streaks',
  'Quizzes',
  'Account',
];

const List<_Faq> _faqs = [
  _Faq('Getting started', 'What is WingLabs?',
      'WingLabs is an AI learning app. You get clear notes, smart quizzes, a study planner and rewards that keep you motivated.'),
  _Faq('Getting started', 'How do I start a course?',
      'Open the Home tab, pick a course card and tap Continue. Your progress is saved automatically.'),
  _Faq('Getting started', 'How do I use the AI Assistant?',
      'Tap the AI Assistant card on Home and ask anything about your topic. It can explain with simple examples and analogies.'),
  _Faq('Points & streaks', 'How do I earn points?',
      'Read a page to get +2 points. Finishing quizzes and keeping your daily streak also earn you points.'),
  _Faq('Points & streaks', 'How does the streak work?',
      'Open the app and earn at least one point every day to keep your streak. If you miss a day, it resets.'),
  _Faq('Points & streaks', 'How do levels work?',
      'Every 500 points you move up one level. Higher levels unlock harder AI quizzes.'),
  _Faq('Quizzes', 'Why are my quizzes getting harder?',
      'As your points and level go up, the AI makes tougher questions for you.'),
  _Faq('Quizzes', 'How do I get my certificate?',
      'Finish all the pages and the final quiz of a course. Your certificate uses the name on your profile.'),
  _Faq('Account', 'How do I change my name or university?',
      'Go to Profile, tap Edit Profile, update your details and press Save.'),
  _Faq('Account', 'How do I change my password?',
      'Open Settings, then Privacy & Security, and choose Change Password.'),
  _Faq('Account', 'How do I switch to dark mode?',
      'Open Profile or Settings and choose Appearance. Pick Light, Dark or Auto (follows your phone).'),
  _Faq('Account', 'How do I log out?',
      'Go to Profile and tap Log Out at the bottom.'),
];

class _HelpSheet extends StatefulWidget {
  const _HelpSheet();

  @override
  State<_HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends State<_HelpSheet> {
  final _search = TextEditingController();
  final _report = TextEditingController();
  String _cat = 'All';
  bool _copied = false;
  bool _showReport = false;
  bool _sending = false;
  bool _sent = false;
  int _rating = 0;
  String _reportType = 'Bug';

  @override
  void dispose() {
    _search.dispose();
    _report.dispose();
    super.dispose();
  }

  List<_Faq> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _faqs.where((f) {
      if (_cat != 'All' && f.category != _cat) return false;
      if (q.isEmpty) return true;
      return f.q.toLowerCase().contains(q) || f.a.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _copyEmail() async {
    await Clipboard.setData(const ClipboardData(text: kSupportEmail));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  Future<void> _sendReport() async {
    if (_report.text.trim().length < 10 || _sending) return;
    setState(() => _sending = true);
    // TODO(backend): POST /support/tickets { type, message }
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = true;
      _showReport = false;
      _report.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: kb),
      child: Container(
        height: h * 0.9,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(4)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  _header(),
                  const SizedBox(height: 16),
                  _searchBox(),
                  const SizedBox(height: 12),
                  _categoryChips(),
                  const SizedBox(height: 14),
                  _faqList(),
                  const SizedBox(height: 22),
                  Text('Contact us', style: headingStyle(size: 18)),
                  const SizedBox(height: 10),
                  _contactCard(),
                  const SizedBox(height: 14),
                  if (_sent) _sentCard(),
                  if (_showReport) _reportCard(),
                  if (!_showReport && !_sent) _reportButton(),
                  const SizedBox(height: 18),
                  _ratingCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, gradient: AppColors.brandGradient),
          child: const Icon(Icons.support_agent_rounded,
              color: Colors.white, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Help & Support', style: headingStyle(size: 21)),
              Text('We usually reply within 24 hours',
                  style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close_rounded, color: AppColors.textGrey),
        ),
      ],
    );
  }

  Widget _searchBox() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.softBlue, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: AppColors.textGrey),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 15.5, color: AppColors.navy),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'Search help articles',
                hintStyle: TextStyle(color: AppColors.textGrey),
              ),
            ),
          ),
          if (_search.text.isNotEmpty)
            GestureDetector(
              onTap: () => setState(_search.clear),
              child: Icon(Icons.cancel_rounded,
                  size: 20, color: AppColors.textGrey),
            ),
        ],
      ),
    );
  }

  Widget _categoryChips() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = _categories[i];
          final sel = c == _cat;
          return Pressable(
            scale: 0.94,
            onTap: () => setState(() => _cat = c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: sel ? AppColors.primary : AppColors.softBlue),
              ),
              child: Text(c,
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : AppColors.textGrey)),
            ),
          );
        },
      ),
    );
  }

  Widget _faqList() {
    final list = _filtered;
    if (list.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: cardDeco(),
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, size: 34, color: AppColors.textGrey),
            const SizedBox(height: 8),
            Text('No results found',
                style: headingStyle(size: 16)),
            const SizedBox(height: 4),
            Text('Try another word, or contact us below.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textGrey)),
          ],
        ),
      );
    }
    return Container(
      decoration: cardDeco(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0)
              Divider(height: 1, color: AppColors.softBlue.withAlpha(150)),
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: ValueKey('${list[i].q}$_cat'),
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                iconColor: AppColors.primary,
                collapsedIconColor: AppColors.textGrey,
                title: Text(list[i].q,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy)),
                children: [
                  Text(list[i].a,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.textGrey)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Row(
        children: [
          const IconBubble(Icons.mail_outline_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Email support',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: AppColors.navy)),
                const SizedBox(height: 2),
                const Text(kSupportEmail,
                    style: TextStyle(fontSize: 13.5, color: AppColors.primary)),
              ],
            ),
          ),
          Pressable(
            scale: 0.94,
            onTap: _copyEmail,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: _copied ? const Color(0xFF1FA971) : AppColors.softBlue2,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 16,
                      color: _copied ? Colors.white : AppColors.primary),
                  const SizedBox(width: 6),
                  Text(_copied ? 'Copied' : 'Copy',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: _copied ? Colors.white : AppColors.primary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportButton() {
    return Pressable(
      onTap: () => setState(() => _showReport = true),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary, width: 1.4),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bug_report_outlined, color: AppColors.primary),
            SizedBox(width: 10),
            Text('Report a problem',
                style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
          ],
        ),
      ),
    );
  }

  Widget _sentCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1FA971).withAlpha(26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF1FA971).withAlpha(90)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF1FA971)),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Thanks! Your report was sent. We will get back to you soon.',
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: AppColors.navy)),
          ),
        ],
      ),
    );
  }

  Widget _reportCard() {
    Widget type(String t) {
      final sel = _reportType == t;
      return Pressable(
        scale: 0.94,
        onTap: () => setState(() => _reportType = t),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.primary : AppColors.softBlue2,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(t,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: sel ? Colors.white : AppColors.primary)),
        ),
      );
    }

    final ok = _report.text.trim().length >= 10;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('Report a problem',
                      style: headingStyle(size: 16.5))),
              GestureDetector(
                onTap: () => setState(() => _showReport = false),
                child: Icon(Icons.close_rounded, color: AppColors.textGrey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            type('Bug'),
            type('Account'),
            type('Suggestion'),
            type('Other'),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _report,
            maxLines: 4,
            maxLength: 500,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 15, color: AppColors.navy),
            decoration: InputDecoration(
              hintText: 'Tell us what went wrong (min 10 characters)',
              hintStyle: TextStyle(color: AppColors.textGrey),
              suffixIcon: VoiceMicButton(
                controller: _report,
                maxLength: 500,
                onChanged: () {
                  if (mounted) setState(() {});
                },
              ),
              filled: true,
              fillColor: AppColors.softBlue2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: ok && !_sending ? _sendReport : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.softBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25)),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white))
                  : const Text('Send report',
                      style:
                          TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text('Enjoying WingLabs?', style: headingStyle(size: 16)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _rating = i);
                    // TODO(backend): POST /support/rating { stars }
                  },
                  child: AnimatedScale(
                    scale: i <= _rating ? 1.15 : 1,
                    duration: const Duration(milliseconds: 180),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                          i <= _rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 36,
                          color: i <= _rating
                              ? const Color(0xFFF5A623)
                              : AppColors.textGrey),
                    ),
                  ),
                ),
            ],
          ),
          if (_rating > 0) ...[
            const SizedBox(height: 8),
            Text(_rating >= 4 ? 'Thank you! We are glad you like it.' : 'Thanks! Tell us how we can improve.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textGrey)),
          ],
        ],
      ),
    );
  }
}
