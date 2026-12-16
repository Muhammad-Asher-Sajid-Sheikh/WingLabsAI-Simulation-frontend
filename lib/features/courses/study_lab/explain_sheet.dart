import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/simple_markdown.dart';
import 'lab_api.dart';
import 'lab_widgets.dart';

/// Neeche se aane wali sheet: kisi bhi point ko AI Tutor se saral karke samjhao.
/// Jawab type hota hua aata hai.
void showExplainSheet(
  BuildContext context, {
  required String slug,
  required String topic,
  required Color color,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.72,
      child: _ExplainSheet(slug: slug, topic: topic, color: color),
    ),
  );
}

class _ExplainSheet extends StatefulWidget {
  final String slug;
  final String topic;
  final Color color;
  const _ExplainSheet(
      {required this.slug, required this.topic, required this.color});

  @override
  State<_ExplainSheet> createState() => _ExplainSheetState();
}

class _ExplainSheetState extends State<_ExplainSheet> {
  String _text = '';
  bool _busy = false;
  bool _closed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    LabPrefs.load();
    _run();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
      _text = '';
    });
    final req = LabRequest(
      mode: 'tutor',
      slug: widget.slug,
      text:
          'Explain this simply in under 100 words, with one tiny example: ${widget.topic}',
      urdu: LabPrefs.urdu.value,
    );
    try {
      await for (final piece in LabApi.stream(req)) {
        if (_closed || !mounted) return;
        setState(() => _text += piece);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: widget.color, size: 22),
              const SizedBox(width: 8),
              Text('Explain simply',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy)),
              const Spacer(),
              const UrduToggle(),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.color.withAlpha(24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(widget.topic,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: AppColors.navy)),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: _text.isEmpty && _busy
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TypingDots(color: widget.color),
                    )
                  : (_error != null && _text.isEmpty)
                      ? Text(_error!,
                          style: TextStyle(color: AppColors.textGrey, height: 1.4))
                      : SelectionArea(child: SimpleMarkdown(_text)),
            ),
          ),
          if (!_busy)
            Row(
              children: [
                MiniAction(
                    icon: Icons.refresh_rounded,
                    label: _error != null ? 'Try again' : 'Explain differently',
                    onTap: _run),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Done'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
