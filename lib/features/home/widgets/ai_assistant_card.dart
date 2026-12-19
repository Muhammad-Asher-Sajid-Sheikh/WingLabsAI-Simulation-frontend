import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voice_input.dart';
import 'home_common.dart';
import 'home_effects.dart';
import 'home_interactive.dart';

/// Quick-question chips. Badalni ho to sirf yeh list badlo.
const List<String> kAiSuggestions = [
  "Explain Bernoulli's principle",
  'What is angle of attack?',
  'Lift vs drag?',
];

const String _defaultQuestion = 'Why does an airplane wing generate lift?';

/// Home ka "Ask Wing AI" card. Sawal likho (ya chip dabao) => [onAsk] call hota hai.
/// Khali chhod kar send karo to default sawal poocha jata hai.
class AiAssistantCard extends StatefulWidget {
  final ValueChanged<String> onAsk;
  const AiAssistantCard({super.key, required this.onAsk});

  @override
  State<AiAssistantCard> createState() => _AiAssistantCardState();
}

class _AiAssistantCardState extends State<AiAssistantCard> {
  final _ctrl = TextEditingController();
  Timer? _hintTimer;
  int _hint = 0;

  /// Text field mein badalte hue sample sawal.
  List<String> get _hints => [_defaultQuestion, ...kAiSuggestions];

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
    _hintTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || _ctrl.text.isNotEmpty) return;
      setState(() => _hint = (_hint + 1) % _hints.length);
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _ask(String q) {
    FocusScope.of(context).unfocus();
    _ctrl.clear();
    widget.onAsk(q);
  }

  void _submit() {
    final t = _ctrl.text.trim();
    _ask(t.isEmpty ? _hints[_hint % _hints.length] : t);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(70),
            blurRadius: 18,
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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(45),
                ),
                child: const Pulse(
                  min: 0.9,
                  max: 1.1,
                  child:
                      Icon(Icons.auto_awesome, color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ask Wing AI',
                        style: headingStyle(size: 18, color: Colors.white)),
                    Text('Your personal aerospace tutor',
                        style: TextStyle(
                            fontSize: 13, color: Color(0xDDFFFFFF))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(left: 16, right: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      TextField(
                        controller: _ctrl,
                        maxLines: 1,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _submit(),
                        style: TextStyle(
                            fontSize: 14, color: AppColors.navy),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      if (_ctrl.text.isEmpty)
                        IgnorePointer(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 450),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                ...previous,
                                if (current != null) current,
                              ],
                            ),
                            transitionBuilder: (c, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.4),
                                  end: Offset.zero,
                                ).animate(a),
                                child: c,
                              ),
                            ),
                            child: Text(
                              _hints[_hint % _hints.length],
                              key: ValueKey(_hint),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.textGrey),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                VoiceMicButton(
                  controller: _ctrl,
                  onChanged: () {
                    if (mounted) setState(() {});
                  },
                ),
                IconButton(
                  onPressed: _submit,
                  tooltip: 'Ask',
                  icon: const Icon(Icons.send_rounded,
                      color: AppColors.primary, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in kAiSuggestions)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Pressable(
                      onTap: () => _ask(s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(40),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(s,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
