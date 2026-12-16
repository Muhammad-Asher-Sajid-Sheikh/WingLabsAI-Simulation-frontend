import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/simple_markdown.dart';
import 'lab_api.dart';
import 'lab_models.dart';

/// Study Lab ke saare screens ke common widgets.

void labSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Upar ki bar: back, rang-barangi icon, title, aur Roman Urdu switch.
class LabTopBar extends StatelessWidget {
  final LabMode mode;
  final List<Widget> actions;
  const LabTopBar({super.key, required this.mode, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.softBlue)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.navy),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: mode.color.withAlpha(36),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(mode.icon, color: mode.color, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mode.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
          ...actions,
          const UrduToggle(),
        ],
      ),
    );
  }
}

/// "Roman Urdu" on/off. Ek jagah badlo to poori Study Lab mein badal jata hai.
class UrduToggle extends StatelessWidget {
  final bool light; // true = gradient (hero) ke upar
  const UrduToggle({super.key, this.light = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LabPrefs.urdu,
      builder: (_, on, __) {
        final fg = light
            ? Colors.white
            : (on ? Colors.white : AppColors.textGrey);
        final bg = light
            ? (on ? Colors.white.withAlpha(70) : Colors.white.withAlpha(32))
            : (on ? AppColors.primaryLight : AppColors.softBlue2);
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            LabPrefs.setUrdu(!on);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.translate_rounded, size: 15, color: fg),
                const SizedBox(width: 5),
                Text('Roman Urdu',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: fg)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Teen uchalte dots: "AI likh raha hai".
class TypingDots extends StatefulWidget {
  final Color color;
  const TypingDots({super.key, required this.color});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withAlpha(
                    (90 + 165 * _wave((_c.value + i * 0.18) % 1.0)).round()),
              ),
              transform: Matrix4.translationValues(
                  0, -4 * _wave((_c.value + i * 0.18) % 1.0), 0),
            ),
        ],
      ),
    );
  }

  /// 0 -> 1 -> 0 lehar.
  double _wave(double t) => t < 0.5 ? t * 2 : (1 - t) * 2;
}

/// AI ka message: chhota avatar + markdown jawab (select/copy ho sakta hai).
class AiBubble extends StatelessWidget {
  final String text;
  final LabMode mode;
  final bool typing; // abhi kuch nahi aaya
  const AiBubble(
      {super.key, required this.text, required this.mode, this.typing = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [mode.color, mode.color.withAlpha(170)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border.all(color: AppColors.softBlue),
              ),
              child: typing
                  ? TypingDots(color: mode.color)
                  : SelectionArea(child: SimpleMarkdown(text)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Student ka message (right side, gradient).
class StudentBubble extends StatelessWidget {
  final String text;
  const StudentBubble(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48, bottom: 14, top: 6),
        padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: SelectableText(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45),
        ),
      ),
    );
  }
}

/// Teach-Back ka score: ghoomta hua circle.
class ScoreRing extends StatelessWidget {
  final int score; // 0..10
  const ScoreRing({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 8
        ? const Color(0xFF1FA971)
        : (score >= 5 ? const Color(0xFFF59E0B) : const Color(0xFFE5484D));
    final label = score >= 8
        ? 'Great understanding!'
        : (score >= 5 ? 'Getting there' : 'Needs more work');
    return Container(
      margin: const EdgeInsets.only(bottom: 10, left: 42),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: score / 10),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 8,
                    backgroundColor: color.withAlpha(40),
                    color: color,
                  ),
                  Center(
                    child: Text('${(v * 10).round()}/10',
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: color)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
                const SizedBox(height: 2),
                Text('Your understanding score',
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Error ki patti + "Try again".
class LabErrorBar extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onClose;
  const LabErrorBar(
      {super.key, required this.message, required this.onRetry, this.onClose});

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFE5484D);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: red.withAlpha(24),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: red.withAlpha(90)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13, height: 1.3, color: AppColors.navy)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

/// Poori screen ka loading / error / khali state.
class LabCenterMessage extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? body;
  final String? buttonText;
  final VoidCallback? onPressed;
  final bool loading;

  const LabCenterMessage({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.body,
    this.buttonText,
    this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PulseIcon(icon: icon, color: color, pulse: loading),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy)),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(body!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14.5, height: 1.5, color: AppColors.textGrey)),
            ],
            if (buttonText != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                ),
                onPressed: onPressed,
                child: Text(buttonText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PulseIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final bool pulse;
  const _PulseIcon(
      {required this.icon, required this.color, required this.pulse});

  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulse) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _PulseIcon old) {
    super.didUpdateWidget(old);
    if (widget.pulse && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.pulse && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final s = 1 + 0.12 * _c.value;
        return Transform.scale(
          scale: s,
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withAlpha(30),
              border: Border.all(color: widget.color.withAlpha(90), width: 2),
            ),
            child: Icon(widget.icon, size: 38, color: widget.color),
          ),
        );
      },
    );
  }
}

/// Aate waqt halka sa neeche se upar fade (hub cards ke liye).
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 40 + widget.index * 55), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: _show ? Offset.zero : const Offset(0, 0.12),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _show ? 1 : 0,
        duration: const Duration(milliseconds: 420),
        child: widget.child,
      ),
    );
  }
}

/// Press karne par thoda sa dabne wala tap.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const PressScale({super.key, required this.child, required this.onTap});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );
  }
}

/// Chhota rounded button (Copy / Regenerate...).
class MiniAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const MiniAction(
      {super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.textGrey),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textGrey)),
          ],
        ),
      ),
    );
  }
}
