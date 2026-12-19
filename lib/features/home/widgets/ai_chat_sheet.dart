import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voice_input.dart';
import '../data/home_service.dart';
import '../models/home_models.dart';

/// Wing AI chat sheet. [question] foran bhej diya jata hai, phir user
/// follow-up bhi pooch sakta hai. Jawab HomeService.repo.askAssistant se aata hai.
Future<void> showAiChatSheet(BuildContext context, String question) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AiChatSheet(firstQuestion: question),
  );
}

class _Msg {
  final String text;
  final bool fromUser;
  final bool isError;
  const _Msg(this.text, {required this.fromUser, this.isError = false});
}

class _AiChatSheet extends StatefulWidget {
  final String firstQuestion;
  const _AiChatSheet({required this.firstQuestion});

  @override
  State<_AiChatSheet> createState() => _AiChatSheetState();
}

class _AiChatSheetState extends State<_AiChatSheet> {
  final List<_Msg> _msgs = [];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _thinking = false;

  @override
  void initState() {
    super.initState();
    _send(widget.firstQuestion);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty || _thinking) return;
    setState(() {
      _msgs.add(_Msg(q, fromUser: true));
      _thinking = true;
    });
    _input.clear();
    _toBottom();
    try {
      final a = await HomeService.repo.askAssistant(q);
      if (!mounted) return;
      setState(() => _msgs.add(_Msg(a, fromUser: false)));
    } on HomeException catch (e) {
      if (!mounted) return;
      setState(() => _msgs.add(_Msg(e.message, fromUser: false, isError: true)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _msgs.add(const _Msg(
          'Could not reach Wing AI. Please try again.',
          fromUser: false,
          isError: true)));
    }
    if (!mounted) return;
    setState(() => _thinking = false);
    _toBottom();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final inset = mq.viewInsets.bottom;
    final height =
        math.min(mq.size.height * 0.85, mq.size.height - inset - mq.padding.top - 8);

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(4)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  const _AiAvatar(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Wing AI',
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: AppColors.navy),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: _msgs.length + (_thinking ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _msgs.length) return const _TypingBubble();
                  return _Bubble(msg: _msgs[i]);
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Container(
                  padding: const EdgeInsets.only(left: 16, right: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.softBlue, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _send,
                          decoration: const InputDecoration(
                            hintText: 'Ask a follow-up…',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      VoiceMicButton(controller: _input),
                      IconButton(
                        onPressed: _thinking ? null : () => _send(_input.text),
                        icon: Icon(Icons.send_rounded,
                            color: _thinking
                                ? AppColors.softBlue
                                : AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiAvatar extends StatelessWidget {
  const _AiAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
          shape: BoxShape.circle, gradient: AppColors.brandGradient),
      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 19),
    );
  }
}

class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final user = msg.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          gradient: user ? AppColors.brandGradient : null,
          color: user ? null : AppColors.surface,
          border: user ? null : Border.all(color: AppColors.softBlue),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(user ? 18 : 4),
            bottomRight: Radius.circular(user ? 4 : 18),
          ),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.35,
            color: user
                ? Colors.white
                : (msg.isError ? Colors.red.shade700 : AppColors.navy),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.softBlue),
          borderRadius: BorderRadius.circular(18),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final t = (_c.value - i * 0.18) % 1.0;
              final o = 0.3 + 0.7 * math.sin(t * math.pi).abs();
              return Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withAlpha((o * 255).round()),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
