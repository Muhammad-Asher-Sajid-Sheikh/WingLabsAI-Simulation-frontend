import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Chhota markdown viewer (koi extra package nahi chahiye).
/// Support: # ## ### headings, - * bullets, 1. numbered, > quote,
/// ``` code blocks, | tables |, **bold**, `code`.
class SimpleMarkdown extends StatelessWidget {
  final String data;
  const SimpleMarkdown(this.data, {super.key});

  static final RegExp _inline = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`)');
  static final RegExp _numbered = RegExp(r'^(\d+)\.\s+(.*)$');
  static final RegExp _tableSep = RegExp(r'^\|?[\s:\-|]+\|?$');

  @override
  Widget build(BuildContext context) {
    final lines = data.replaceAll('\r\n', '\n').split('\n');
    final out = <Widget>[];
    final code = <String>[];
    bool inCode = false;

    for (final raw in lines) {
      final t = raw.trim();

      if (t.startsWith('```')) {
        if (inCode) {
          out.add(_codeBlock(code.join('\n')));
          code.clear();
          inCode = false;
        } else {
          inCode = true;
        }
        continue;
      }
      if (inCode) {
        code.add(raw);
        continue;
      }

      if (t.isEmpty) {
        out.add(const SizedBox(height: 8));
      } else if (t.startsWith('### ')) {
        out.add(_heading(t.substring(4), 17));
      } else if (t.startsWith('## ')) {
        out.add(_heading(t.substring(3), 20));
      } else if (t.startsWith('# ')) {
        out.add(_heading(t.substring(2), 24));
      } else if (t.startsWith('- ') || t.startsWith('* ')) {
        out.add(_bullet('•', t.substring(2)));
      } else if (_numbered.hasMatch(t)) {
        final m = _numbered.firstMatch(t)!;
        out.add(_bullet('${m.group(1)}.', m.group(2) ?? ''));
      } else if (t.startsWith('> ')) {
        out.add(_quote(t.substring(2)));
      } else if (t.startsWith('|')) {
        if (_tableSep.hasMatch(t)) continue;
        out.add(_tableRow(t));
      } else {
        out.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text.rich(_spans(t, _body())),
        ));
      }
    }
    if (inCode && code.isNotEmpty) out.add(_codeBlock(code.join('\n')));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: out,
    );
  }

  TextStyle _body({FontWeight? weight}) => TextStyle(
        fontSize: 15.5,
        height: 1.6,
        color: AppColors.navy,
        fontWeight: weight,
      );

  TextSpan _spans(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    int last = 0;
    for (final m in _inline.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      final s = m.group(0)!;
      if (s.startsWith('**')) {
        spans.add(TextSpan(
          text: s.substring(2, s.length - 2),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ));
      } else {
        spans.add(TextSpan(
          text: s.substring(1, s.length - 1),
          style: TextStyle(
            fontFamily: 'monospace',
            backgroundColor: AppColors.softBlue2,
            color: AppColors.primaryLight,
          ),
        ));
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: base, children: spans);
  }

  Widget _heading(String text, double size) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
            height: 1.3,
          ),
        ),
      );

  Widget _bullet(String marker, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(marker,
                  style: _body(weight: FontWeight.w700)
                      .copyWith(color: AppColors.primaryLight)),
            ),
            Expanded(child: Text.rich(_spans(text, _body()))),
          ],
        ),
      );

  Widget _quote(String text) => Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.softBlue2,
          border: const Border(
            left: BorderSide(color: AppColors.primaryLight, width: 4),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text.rich(_spans(text, _body())),
      );

  Widget _codeBlock(String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1526),
          borderRadius: BorderRadius.circular(14),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13.5,
              height: 1.5,
              color: Color(0xFFE6EDFF),
            ),
          ),
        ),
      );

  Widget _tableRow(String line) {
    var cells = line.split('|').map((c) => c.trim()).toList();
    if (cells.isNotEmpty && cells.first.isEmpty) cells = cells.sublist(1);
    if (cells.isNotEmpty && cells.last.isEmpty) {
      cells = cells.sublist(0, cells.length - 1);
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.softBlue)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in cells)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text.rich(
                  _spans(c, _body().copyWith(fontSize: 13.5, height: 1.4)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
