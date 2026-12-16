import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/api/api_client.dart';
import '../../../core/constants/app_colors.dart';
import 'explain_sheet.dart';
import 'lab_api.dart';
import 'lab_models.dart';
import 'lab_widgets.dart';

class _Card {
  final String q;
  final String a;
  bool? known; // null = abhi dekha nahi
  _Card(this.q, this.a);
}

/// Flip hone wale flashcards: tap = palto, swipe = agla card,
/// "Got it" / "Review again" se apni progress track karo.
class FlashcardsScreen extends StatefulWidget {
  final String slug;
  final LabMode mode;
  const FlashcardsScreen({super.key, required this.slug, required this.mode});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  List<_Card> _deck = [];
  bool _loading = true;
  String? _error;
  int _i = 0;
  int _round = 0; // naya deck = naya PageView
  PageController _pc = PageController();

  LabMode get m => widget.mode;

  @override
  void initState() {
    super.initState();
    LabPrefs.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await LabApi.ask(LabRequest(
        mode: 'flashcards',
        slug: widget.slug,
        urdu: LabPrefs.urdu.value,
      ));
      if (!mounted) return;
      if (r.cards.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'No flashcards could be made. Please try again.';
        });
        return;
      }
      _newDeck([for (final c in r.cards) _Card(c['q'] ?? '', c['a'] ?? '')]);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  void _newDeck(List<_Card> cards) {
    final old = _pc;
    setState(() {
      _deck = cards;
      _i = 0;
      _round++;
      _pc = PageController();
      _loading = false;
      _error = null;
    });
    // purana controller agle frame mein hatao (PageView abhi use kar raha ho sakta hai)
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  int get _knownCount => _deck.where((c) => c.known == true).length;
  int get _judged => _deck.where((c) => c.known != null).length;
  bool get _finished => _deck.isNotEmpty && _judged == _deck.length;

  void _mark(bool known) {
    HapticFeedback.lightImpact();
    setState(() => _deck[_i].known = known);
    if (_finished) {
      setState(() {}); // summary dikhao
      return;
    }
    // agla na-dekha hua card
    var next = -1;
    for (var k = 1; k <= _deck.length; k++) {
      final idx = (_i + k) % _deck.length;
      if (_deck[idx].known == null) {
        next = idx;
        break;
      }
    }
    if (next >= 0 && _pc.hasClients) {
      _pc.animateToPage(next,
          duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  void _reviewMissed() {
    final missed = [
      for (final c in _deck)
        if (c.known != true) _Card(c.q, c.a)
    ];
    _newDeck(missed);
  }

  void _restart() {
    _newDeck([for (final c in _deck) _Card(c.q, c.a)]..shuffle());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            LabTopBar(mode: m),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return LabCenterMessage(
        icon: m.icon,
        color: m.color,
        title: 'Making your flashcards...',
        body: 'Picking the most important ideas from your lessons.',
        loading: true,
      );
    }
    if (_error != null) {
      return LabCenterMessage(
        icon: Icons.cloud_off_rounded,
        color: const Color(0xFFE5484D),
        title: 'Could not make cards',
        body: _error,
        buttonText: 'Try again',
        onPressed: _load,
      );
    }
    if (_finished) return _summary();
    return _deckView();
  }

  // ---------------- deck ----------------

  Widget _deckView() {
    final total = _deck.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 4),
          child: Column(
            children: [
              Row(
                children: [
                  Text('Card ${_i + 1} of $total',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.textGrey)),
                  const Spacer(),
                  _pill(Icons.check_circle_rounded, '$_knownCount',
                      const Color(0xFF1FA971)),
                  const SizedBox(width: 8),
                  _pill(Icons.replay_rounded, '${_judged - _knownCount}',
                      const Color(0xFFE5484D)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _judged / total,
                  minHeight: 7,
                  backgroundColor: AppColors.softBlue,
                  color: m.color,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            key: ValueKey('deck$_round'),
            controller: _pc,
            itemCount: total,
            onPageChanged: (p) => setState(() => _i = p),
            itemBuilder: (_, idx) => Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
              child: _FlipCard(
                key: ValueKey('card$_round-$idx'),
                card: _deck[idx],
                color: m.color,
                number: idx + 1,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Text('Tap the card to flip  •  swipe for next',
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
          child: Row(
            children: [
              Expanded(
                child: _bigBtn(
                  label: 'Review again',
                  icon: Icons.replay_rounded,
                  color: const Color(0xFFE5484D),
                  onTap: () => _mark(false),
                ),
              ),
              const SizedBox(width: 10),
              _iconBtn(
                Icons.lightbulb_outline_rounded,
                () => showExplainSheet(
                  context,
                  slug: widget.slug,
                  topic: _deck[_i].q,
                  color: m.color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _bigBtn(
                  label: 'Got it',
                  icon: Icons.check_rounded,
                  color: const Color(0xFF1FA971),
                  onTap: () => _mark(true),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pill(IconData icon, String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(28),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(text,
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 13, color: color)),
          ],
        ),
      );

  Widget _bigBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        height: 54,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color.withAlpha(30),
            foregroundColor: color,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(27),
              side: BorderSide(color: color.withAlpha(120), width: 1.4),
            ),
          ),
          onPressed: onTap,
          icon: Icon(icon, size: 20),
          label: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
        ),
      );

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: m.color.withAlpha(28),
            shape: BoxShape.circle,
            border: Border.all(color: m.color.withAlpha(110), width: 1.4),
          ),
          child: Icon(icon, color: m.color),
        ),
      );

  // ---------------- summary ----------------

  Widget _summary() {
    final total = _deck.length;
    final known = _knownCount;
    final missed = total - known;
    final pct = total == 0 ? 0 : (known * 100 / total).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      children: [
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: known / total),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 12,
                    backgroundColor: AppColors.softBlue,
                    color: const Color(0xFF1FA971),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${(v * 100).round()}%',
                            style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy)),
                        Text('known',
                            style: TextStyle(color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          pct == 100
              ? 'Perfect round!'
              : (pct >= 60 ? 'Nice work!' : 'Keep going, you are learning'),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy),
        ),
        const SizedBox(height: 6),
        Text('You knew $known of $total cards.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textGrey)),
        const SizedBox(height: 26),
        if (missed > 0)
          _bigFull(
            'Review $missed missed card${missed == 1 ? '' : 's'}',
            Icons.replay_rounded,
            const Color(0xFFE5484D),
            _reviewMissed,
          ),
        _bigFull('Shuffle & restart', Icons.shuffle_rounded, m.color, _restart),
        _bigFull('Make new cards', Icons.auto_awesome_rounded,
            const Color(0xFF7C5CFF), _load),
      ],
    );
  }

  Widget _bigFull(String label, IconData icon, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(27)),
          ),
          onPressed: onTap,
          icon: Icon(icon, size: 20),
          label: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ),
    );
  }
}

/// 3D flip hone wala card. Aage sawal, peeche jawab.
class _FlipCard extends StatefulWidget {
  final _Card card;
  final Color color;
  final int number;
  const _FlipCard(
      {super.key,
      required this.card,
      required this.color,
      required this.number});

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() {
    HapticFeedback.selectionClick();
    if (_c.status == AnimationStatus.completed ||
        _c.status == AnimationStatus.forward) {
      _c.reverse();
    } else {
      _c.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Curves.easeInOut.transform(_c.value);
          final angle = t * math.pi;
          final showBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _face(back: true),
                  )
                : _face(back: false),
          );
        },
      ),
    );
  }

  Widget _face({required bool back}) {
    final color = widget.color;
    final text = back ? widget.card.a : widget.card.q;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: back
            ? LinearGradient(
                colors: [color, color.withAlpha(200)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: back ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: back ? Colors.transparent : color.withAlpha(120), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(back ? 80 : 36),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: back ? Colors.white.withAlpha(50) : color.withAlpha(30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  back ? 'ANSWER' : 'QUESTION',
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800,
                    color: back ? Colors.white : color,
                  ),
                ),
              ),
              const Spacer(),
              Icon(Icons.touch_app_rounded,
                  size: 20,
                  color: back ? Colors.white70 : AppColors.textGrey),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: back ? 19 : 22,
                    height: 1.4,
                    fontWeight: back ? FontWeight.w600 : FontWeight.w800,
                    color: back ? Colors.white : AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
