import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';

/// Backend ke highlight tools: /ai/analogy, /ai/example, /ai/quiz-from-text.
void showAiTools(BuildContext context, {required String text, int? pageId}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.75,
      child: _AiTools(
        // backend ki limit 3000 characters
        text: text.length > 3000 ? text.substring(0, 3000) : text,
        pageId: pageId,
      ),
    ),
  );
}

class _AiTools extends StatefulWidget {
  final String text;
  final int? pageId;
  const _AiTools({required this.text, this.pageId});

  @override
  State<_AiTools> createState() => _AiToolsState();
}

class _AiToolsState extends State<_AiTools> {
  bool _busy = false;
  bool _urdu = false;
  String? _answer;
  List<dynamic> _quiz = [];

  Future<void> _run(String path) async {
    setState(() {
      _busy = true;
      _answer = null;
      _quiz = [];
    });
    try {
      final r = await ApiClient.instance.post(
        '/ai/$path',
        body: {
          'text': widget.text,
          'page_id': widget.pageId,
          'language': _urdu ? 'roman_urdu' : 'english',
        },
        timeout: ApiConfig.aiTimeout,
      ) as Map<String, dynamic>;
      _answer = r['result'] as String?;
      _quiz = (r['questions'] as List?) ?? [];
    } on ApiException catch (e) {
      _answer = e.message;
    } catch (_) {
      _answer = 'Something went wrong. Please try again.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _button(String label, String path) => FilledButton.tonal(
        onPressed: _busy ? null : () => _run(path),
        child: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          _button('Analogy', 'analogy'),
          _button('Example', 'example'),
          _button('Quick quiz', 'quiz-from-text'),
          FilterChip(
            label: const Text('Roman Urdu'),
            selected: _urdu,
            onSelected: (v) => setState(() => _urdu = v),
          ),
        ]),
        const SizedBox(height: 16),
        if (_busy) const Center(child: CircularProgressIndicator()),
        if (_answer != null) SelectableText(_answer!),
        for (final q in _quiz)
          ExpansionTile(
            title: Text('${q['question']}'),
            subtitle: Text([
              for (var i = 0; i < (q['options'] as List).length; i++)
                '${i + 1}. ${q['options'][i]}'
            ].join('\n')),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    'Jawab: ${(q['correct_index'] as int) + 1}\n${q['explanation']}'),
              ),
            ],
          ),
      ],
    );
  }
}
