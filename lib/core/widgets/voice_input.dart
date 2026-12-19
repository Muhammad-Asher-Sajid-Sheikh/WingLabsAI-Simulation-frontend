import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../constants/app_colors.dart';

/// Mic button jo kisi bhi TextField ke saath lagta hai.
///
/// Use (TextField ke suffixIcon ya Row mein):
///   VoiceMicButton(controller: _input)
///
/// Bolne par text usi controller mein likha jata hai, aur jo pehle se likha
/// hota hai wo nahi mitta (typing + voice dono saath chalte hain).
class VoiceMicButton extends StatefulWidget {
  final TextEditingController controller;
  final Color? color;
  final double size;

  /// Text ki max length (maxLength wale fields ke liye). null = no limit.
  final int? maxLength;

  /// Voice se text aane par (har update par) call hota hai.
  final VoidCallback? onChanged;

  const VoiceMicButton({
    super.key,
    required this.controller,
    this.color,
    this.size = 24,
    this.maxLength,
    this.onChanged,
  });

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton>
    with SingleTickerProviderStateMixin {
  static final stt.SpeechToText _speech = stt.SpeechToText();
  static bool _ready = false;
  static _VoiceMicButtonState? _active; // abhi kaun sun raha hai

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool _listening = false;
  String _before = '';

  @override
  void dispose() {
    if (_listening) _speech.cancel();
    if (identical(_active, this)) _active = null;
    _pulse.dispose();
    super.dispose();
  }

  void _setListening(bool v) {
    if (!mounted) return;
    setState(() => _listening = v);
    if (v) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggle() async {
    if (_listening) {
      await _speech.stop();
      _setListening(false);
      return;
    }

    if (!_ready) {
      try {
        _ready = await _speech.initialize();
      } catch (_) {
        _ready = false;
      }
      if (!_ready) {
        _toast('Voice input is not available. Please allow microphone access.');
        return;
      }
    }

    // Koi aur mic chal raha ho to usay band karo.
    final other = _active;
    if (other != null && !identical(other, this)) {
      other._setListening(false);
      await _speech.cancel();
    }
    _active = this;
    // Status/error ab isi button ko milenge.
    _speech.statusListener = (s) {
      if (s == 'done' || s == 'notListening') _setListening(false);
    };
    _speech.errorListener = (_) => _setListening(false);

    FocusManager.instance.primaryFocus?.unfocus();
    final t = widget.controller.text.trimRight();
    _before = t.isEmpty ? '' : '$t ';
    _setListening(true);

    await _speech.listen(
      onResult: (r) {
        var text = '$_before${r.recognizedWords}';
        final max = widget.maxLength;
        if (max != null && text.length > max) text = text.substring(0, max);
        widget.controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        widget.onChanged?.call();
        if (r.finalResult) _setListening(false);
      },
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 6),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? AppColors.primaryLight;
    const red = Color(0xFFE5484D);
    return IconButton(
      tooltip: _listening ? 'Stop' : 'Speak',
      onPressed: _toggle,
      icon: AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) {
          final glow = _listening ? 0.15 + _pulse.value * 0.25 : 0.0;
          return Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _listening ? red.withAlpha((255 * (glow)).round()) : null,
            ),
            child: Icon(
              _listening ? Icons.stop_circle_rounded : Icons.mic_rounded,
              color: _listening ? red : base,
              size: widget.size,
            ),
          );
        },
      ),
    );
  }
}
