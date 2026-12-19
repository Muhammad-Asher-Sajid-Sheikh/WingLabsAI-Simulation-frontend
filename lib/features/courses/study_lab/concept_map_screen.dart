import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/api/api_client.dart';
import '../../../core/widgets/voice_input.dart';
import '../../../core/constants/app_colors.dart';
import 'explain_sheet.dart';
import 'lab_api.dart';
import 'lab_models.dart';
import 'lab_widgets.dart';

class _Branch {
  final String label;
  final List<String> points;
  _Branch(this.label, this.points);
}

const List<Color> _branchColors = [
  Color(0xFF2B7BFF),
  Color(0xFFFF8A1F),
  Color(0xFF1FA971),
  Color(0xFFE8479B),
  Color(0xFF7C5CFF),
  Color(0xFF0EA5E9),
  Color(0xFFF59E0B),
  Color(0xFFE5484D),
];

/// Concept map: beech mein main topic, uske neeche rang-barangi branches.
/// Branch tap karo = khulti/band hoti hai. Point tap karo = AI samjhata hai.
class ConceptMapScreen extends StatefulWidget {
  final String slug;
  final String courseTitle;
  final LabMode mode;
  const ConceptMapScreen({
    super.key,
    required this.slug,
    required this.courseTitle,
    required this.mode,
  });

  @override
  State<ConceptMapScreen> createState() => _ConceptMapScreenState();
}

class _ConceptMapScreenState extends State<ConceptMapScreen> {
  final TextEditingController _topic = TextEditingController();
  String _title = '';
  List<_Branch> _branches = [];
  final Set<int> _open = {};
  bool _loading = true;
  String? _error;

  LabMode get m => widget.mode;

  @override
  void initState() {
    super.initState();
    LabPrefs.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await LabApi.ask(LabRequest(
        mode: 'map',
        slug: widget.slug,
        text: _topic.text.trim(),
        urdu: LabPrefs.urdu.value,
      ));
      if (!mounted) return;
      final branches = <_Branch>[];
      final tree = r.tree;
      var title = widget.courseTitle;
      if (tree != null) {
        final t = '${tree['title'] ?? ''}'.trim();
        if (t.isNotEmpty) title = t;
        final raw = tree['branches'];
        if (raw is List) {
          for (final b in raw) {
            if (b is! Map) continue;
            final label = '${b['label'] ?? ''}'.trim();
            if (label.isEmpty) continue;
            final pts = <String>[];
            final rp = b['points'];
            if (rp is List) {
              for (final p in rp) {
                final s = '$p'.trim();
                if (s.isNotEmpty) pts.add(s);
              }
            }
            branches.add(_Branch(label, pts));
          }
        }
      }
      if (branches.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'No map could be made. Please try again.';
        });
        return;
      }
      setState(() {
        _title = title;
        _branches = branches;
        _open
          ..clear()
          ..add(0);
        _loading = false;
      });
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

  bool get _allOpen => _branches.isNotEmpty && _open.length == _branches.length;

  void _toggleAll() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_allOpen) {
        _open.clear();
      } else {
        _open
          ..clear()
          ..addAll(List<int>.generate(_branches.length, (i) => i));
      }
    });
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
    if (_loading && _branches.isEmpty) {
      return LabCenterMessage(
        icon: m.icon,
        color: m.color,
        title: 'Drawing your concept map...',
        body: m.intro,
        loading: true,
      );
    }
    if (_error != null && _branches.isEmpty) {
      return LabCenterMessage(
        icon: Icons.cloud_off_rounded,
        color: const Color(0xFFE5484D),
        title: 'Could not make the map',
        body: _error,
        buttonText: 'Try again',
        onPressed: _load,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        _topicField(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: LabErrorBar(message: _error!, onRetry: _load),
          ),
        const SizedBox(height: 16),
        AnimatedOpacity(
          opacity: _loading ? 0.35 : 1,
          duration: const Duration(milliseconds: 200),
          child: Column(
            children: [
              _root(),
              for (var i = 0; i < _branches.length; i++)
                FadeSlideIn(
                  key: ValueKey('b$i${_branches[i].label}'),
                  index: i,
                  child: _branchTile(i),
                ),
            ],
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _topicField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _topic,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _load(),
            style: TextStyle(color: AppColors.navy),
            decoration: InputDecoration(
              hintText: 'Focus on a topic (optional)',
              hintStyle: TextStyle(color: AppColors.textGrey),
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.textGrey),
              suffixIcon: VoiceMicButton(controller: _topic, color: m.color),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: AppColors.softBlue),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: AppColors.softBlue),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: m.color, width: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _loading ? null : _load,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: m.color, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _root() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [m.color, m.color.withAlpha(190)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: m.color.withAlpha(80),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.hub_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_title,
                    style: const TextStyle(
                        fontSize: 19,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
              GestureDetector(
                onTap: _toggleAll,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(46),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(_allOpen ? 'Collapse' : 'Expand all',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
        // root se branches tak seedhi line
        Container(width: 3, height: 18, color: m.color.withAlpha(90)),
      ],
    );
  }

  Widget _branchTile(int i) {
    final b = _branches[i];
    final color = _branchColors[i % _branchColors.length];
    final open = _open.contains(i);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(open ? 150 : 80), width: 1.5),
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (!_open.add(i)) _open.remove(i);
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withAlpha(36),
                        shape: BoxShape.circle,
                      ),
                      child: Text('${i + 1}',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, color: color)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(b.label,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy)),
                    ),
                    Text('${b.points.length}',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textGrey)),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: color),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Column(
                        children: [
                          for (final p in b.points) _point(b, p, color),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _point(_Branch b, String p, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showExplainSheet(
          context,
          slug: widget.slug,
          topic: '${b.label}: $p',
          color: color,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: color.withAlpha(22),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(p,
                    style: TextStyle(
                        fontSize: 14.5,
                        height: 1.35,
                        color: AppColors.navy,
                        fontWeight: FontWeight.w600)),
              ),
              Icon(Icons.lightbulb_outline_rounded,
                  size: 18, color: color.withAlpha(200)),
            ],
          ),
        ),
      ),
    );
  }
}
