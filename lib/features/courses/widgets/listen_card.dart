import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../../core/constants/app_colors.dart';

/// Lesson ko awaaz mein sunata hai (Text-to-Speech).
/// Pause = ruk jao aur wahin se aage chalo. Lambe lesson chhote hisson mein
/// bol diye jaate hain (Android ki text limit ki wajah se).
class LessonSpeaker extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  List<String> _chunks = [];
  int _i = 0;
  bool _ready = false;

  bool speaking = false;
  bool paused = false;

  /// Speed: 0.5 = normal.
  static const rates = [0.4, 0.5, 0.6, 0.75];
  static const rateLabels = ['0.75x', '1x', '1.25x', '1.5x'];
  int rateIndex = 1;

  int get total => _chunks.length;
  int get done => _i.clamp(0, total);
  double get progress => total == 0 ? 0 : done / total;

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    await _tts.setLanguage('en-US');
    await _tts.setPitch(1.0);
    await _tts.setSpeechRate(rates[rateIndex]);
    _tts.setCompletionHandler(() {
      if (!speaking) return;
      _i++;
      _speakCurrent();
    });
    _tts.setErrorHandler((_) {
      speaking = false;
      paused = false;
      notifyListeners();
    });
  }

  /// Markdown se wo cheezein hatao jo bolne mein ajeeb lagti hain.
  static String clean(String md) {
    var t = md;
    t = t.replaceAll(RegExp(r'```[\s\S]*?```'), '\nCode example skipped.\n');
    t = t.replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '');
    t = t.replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1] ?? '');
    t = t.replaceAllMapped(RegExp(r'`([^`]*)`'), (m) => m[1] ?? '');
    t = t.replaceAll(RegExp(r'<[^>]+>'), ' ');
    t = t.replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '');
    t = t.replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '');
    t = t.replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '');
    t = t.replaceAll(RegExp(r'^[\s\-:|]+$', multiLine: true), '');
    t = t.replaceAll(RegExp(r'[*~|]+'), '');
    t = t.replaceAll('_', ' ');
    t = t.replaceAll(RegExp(r'[ \t]+'), ' ');
    t = t.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return t.trim();
  }

  static List<String> _split(String text, {int max = 1500}) {
    final out = <String>[];
    var cur = StringBuffer();
    for (final para in text.split(RegExp(r'\n\s*\n'))) {
      final p = para.replaceAll('\n', ' ').trim();
      if (p.isEmpty) continue;
      // bohat lamba paragraph: jumlon mein todo
      final parts = p.length > max
          ? p.split(RegExp(r'(?<=[.!?])\s+'))
          : [p];
      for (final s in parts) {
        if (cur.length + s.length + 1 > max && cur.isNotEmpty) {
          out.add(cur.toString());
          cur = StringBuffer();
        }
        cur.write('$s ');
      }
    }
    if (cur.toString().trim().isNotEmpty) out.add(cur.toString());
    return out;
  }

  Future<void> _speakCurrent() async {
    if (_i >= _chunks.length) {
      speaking = false;
      paused = false;
      _i = 0;
      notifyListeners();
      return;
    }
    notifyListeners();
    await _tts.speak(_chunks[_i]);
  }

  /// Play / Pause / Resume ek hi button se.
  Future<void> toggle(String title, String markdown) async {
    await _init();
    if (speaking) {
      speaking = false;
      paused = true;
      await _tts.stop();
      notifyListeners();
      return;
    }
    if (!paused || _chunks.isEmpty) {
      _chunks = _split('$title.\n\n${clean(markdown)}');
      _i = 0;
    }
    if (_chunks.isEmpty) return;
    speaking = true;
    paused = false;
    await _speakCurrent();
  }

  Future<void> stop() async {
    if (!speaking && !paused) return;
    speaking = false;
    paused = false;
    _i = 0;
    if (_ready) await _tts.stop();
    notifyListeners();
  }

  Future<void> cycleRate() async {
    await _init();
    rateIndex = (rateIndex + 1) % rates.length;
    await _tts.setSpeechRate(rates[rateIndex]);
    if (speaking) {
      // naya speed isi hisse se dobara shuru
      await _tts.stop();
      await _speakCurrent();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    speaking = false;
    if (_ready) _tts.stop();
    super.dispose();
  }
}

class ListenCard extends StatelessWidget {
  final LessonSpeaker speaker;
  final String title;
  final String markdown;
  const ListenCard(
      {super.key,
      required this.speaker,
      required this.title,
      required this.markdown});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: speaker,
      builder: (context, _) {
        final active = speaker.speaking || speaker.paused;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.softBlue),
          ),
          child: Column(
            children: [
              Row(children: [
                InkWell(
                  onTap: () => speaker.toggle(title, markdown),
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                        gradient: AppColors.brandGradient, shape: BoxShape.circle),
                    child: Icon(
                      speaker.speaking
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          speaker.speaking
                              ? 'Listening...'
                              : speaker.paused
                                  ? 'Paused'
                                  : 'Listen to this lesson',
                          style: TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 15),
                        ),
                        Text(
                          active
                              ? 'Part ${(speaker.done + 1).clamp(1, speaker.total)} of ${speaker.total}'
                              : 'Read aloud, hands-free',
                          style: TextStyle(
                              color: AppColors.textGrey, fontSize: 12.5),
                        ),
                      ]),
                ),
                if (active)
                  IconButton(
                    tooltip: 'Stop',
                    icon: Icon(Icons.stop_rounded, color: AppColors.navy),
                    onPressed: speaker.stop,
                  ),
                TextButton(
                  onPressed: speaker.cycleRate,
                  child: Text(LessonSpeaker.rateLabels[speaker.rateIndex]),
                ),
              ]),
              if (active) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                      value: speaker.progress, minHeight: 4),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
