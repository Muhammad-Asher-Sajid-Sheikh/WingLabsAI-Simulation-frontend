import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../models/home_models.dart';
import 'home_common.dart';
import 'home_effects.dart';
import 'home_interactive.dart';

enum _Filter { all, todo, done }

const List<Color> _subjectColors = [
  Color(0xFF2B7BFF),
  Color(0xFF7C5CFF),
  Color(0xFF00A99D),
  Color(0xFFE8479B),
  Color(0xFFFF8A1F),
  Color(0xFF0EA5E9),
];

Color _subjectColor(String subject) =>
    _subjectColors[subject.toLowerCase().codeUnits.fold<int>(0, (a, b) => a + b) %
        _subjectColors.length];

String _todayLabel() {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final n = DateTime.now();
  return '${days[n.weekday - 1]}, ${n.day} ${months[n.month - 1]}';
}

String _minutes(int m) {
  if (m < 60) return '$m min';
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? '${h}h' : '${h}h ${r}m';
}

/// Home ka Study Planner: aaj ke tasks.
/// - tick: [onToggle]   - left swipe: [onDelete]   - "+": [onAdd]
/// - "Start" / timer dabao: [onFocus] (focus timer)
/// - All / To do / Done filter (sirf UI, data wohi rehta hai)
/// - saare tasks tick hote hi confetti
/// HomeTab backend ko update karta hai, yahan koi data logic nahi.
class StudyPlannerCard extends StatefulWidget {
  final List<StudyTask> tasks;
  final void Function(StudyTask task, bool done) onToggle;
  final VoidCallback onAdd;
  final void Function(StudyTask task) onDelete;
  final void Function(StudyTask task) onFocus;

  const StudyPlannerCard({
    super.key,
    required this.tasks,
    required this.onToggle,
    required this.onAdd,
    required this.onDelete,
    required this.onFocus,
  });

  @override
  State<StudyPlannerCard> createState() => _StudyPlannerCardState();
}

class _StudyPlannerCardState extends State<StudyPlannerCard> {
  _Filter _filter = _Filter.all;
  int _burst = 0;

  static int _doneCount(List<StudyTask> t) => t.where((e) => e.done).length;
  late int _prevDone = _doneCount(widget.tasks);

  @override
  void didUpdateWidget(covariant StudyPlannerCard old) {
    super.didUpdateWidget(old);
    // HomeTab same list ko badalta hai, isliye pichla count apne paas rakha hai.
    final nd = _doneCount(widget.tasks);
    if (nd > _prevDone && widget.tasks.isNotEmpty && nd == widget.tasks.length) {
      _burst++;
      HapticFeedback.mediumImpact();
    }
    _prevDone = nd;
  }

  String _message(int total, int done) {
    if (total == 0) return 'Plan your day, one small step at a time.';
    if (done == total) return 'All done, great work! 🎉';
    if (done == 0) return 'Pick one task and start. You can do it!';
    return 'Nice going, keep the streak alive!';
  }

  String _emptyText(int total) {
    if (total == 0) return 'No tasks for today yet.';
    if (_filter == _Filter.todo) return 'All caught up! 🎉';
    return 'Nothing done yet. You can do it!';
  }

  // ---------------- upar ka gradient banner ----------------

  Widget _banner(int total, int done, int minutesLeft) {
    final value = total == 0 ? 0.0 : done / total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2B7BFF), Color(0xFF6A4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2B7BFF).withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: value),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 8,
                    backgroundColor: Colors.white.withAlpha(60),
                    color: Colors.white,
                  ),
                  Center(
                    child: Text('${(v * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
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
                Text(_todayLabel(),
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: Colors.white.withAlpha(200))),
                const SizedBox(height: 2),
                const Text("Today's plan",
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Text(
                    total == 0
                        ? _message(total, done)
                        : '$done of $total done'
                            '${minutesLeft > 0 ? '  •  ${_minutes(minutesLeft)} left' : ''}',
                    key: ValueKey('$done/$total/$minutesLeft'),
                    style: TextStyle(
                        fontSize: 13, color: Colors.white.withAlpha(225)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- filter ----------------

  Widget _segment(String label, int count, _Filter f) {
    final sel = _filter == f;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_filter == f) return;
          HapticFeedback.selectionClick();
          setState(() => _filter = f);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: sel ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: sel
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(20),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : const [],
          ),
          alignment: Alignment.center,
          child: Text('$label  $count',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: sel ? AppColors.primaryLight : AppColors.textGrey)),
        ),
      ),
    );
  }

  Widget _segments(int total, int done) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _segment('All', total, _Filter.all),
          _segment('To do', total - done, _Filter.todo),
          _segment('Done', done, _Filter.done),
        ],
      ),
    );
  }

  // ---------------- add button ----------------

  Widget _addButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onAdd();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withAlpha(20),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: AppColors.primaryLight.withAlpha(110), width: 1.4),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: AppColors.primaryLight, size: 22),
            SizedBox(width: 6),
            Text('Add a task',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryLight)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    final doneCount = _doneCount(tasks);
    final total = tasks.length;
    final minutesLeft =
        tasks.where((t) => !t.done).fold<int>(0, (a, t) => a + t.durationMin);

    final visible = tasks.where((t) {
      if (_filter == _Filter.todo) return !t.done;
      if (_filter == _Filter.done) return t.done;
      return true;
    }).toList();

    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _banner(total, doneCount, minutesLeft),
              if (total > 0) ...[
                const SizedBox(height: 12),
                _segments(total, doneCount),
              ],
              const SizedBox(height: 12),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: visible.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                  total == 0
                                      ? Icons.edit_calendar_rounded
                                      : Icons.celebration_rounded,
                                  size: 40,
                                  color: AppColors.primaryLight.withAlpha(150)),
                              const SizedBox(height: 8),
                              Text(_emptyText(total),
                                  style: TextStyle(
                                      color: AppColors.textGrey, fontSize: 14)),
                            ],
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (final t in visible)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Dismissible(
                                key: ValueKey(t.id),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => widget.onDelete(t),
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE5484D),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.white),
                                ),
                                child: FadeSlideIn(
                                  child: _TaskCard(
                                    task: t,
                                    onToggle: widget.onToggle,
                                    onFocus: widget.onFocus,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              _addButton(),
              if (total > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 2),
                  child: Center(
                    child: Text('Swipe left to delete  •  Tap Start to focus',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.textGrey)),
                  ),
                ),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ConfettiOverlay(trigger: _burst),
            ),
          ),
        ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  final StudyTask task;
  final void Function(StudyTask task, bool done) onToggle;
  final void Function(StudyTask task) onFocus;
  const _TaskCard({
    required this.task,
    required this.onToggle,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    final done = task.done;
    final accent = _subjectColor(task.subject);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle(task, !done);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: done ? AppColors.softBlue2 : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.softBlue, width: 1.2),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: done ? accent.withAlpha(90) : accent,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done ? accent : Colors.transparent,
                            border: Border.all(
                                color: done ? accent : AppColors.textGrey.withAlpha(140),
                                width: 2),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 380),
                            switchInCurve: Curves.elasticOut,
                            transitionBuilder: (c, a) =>
                                ScaleTransition(scale: a, child: c),
                            child: done
                                ? const Icon(Icons.check_rounded,
                                    key: ValueKey('on'),
                                    size: 18,
                                    color: Colors.white)
                                : const SizedBox.shrink(key: ValueKey('off')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                  color: done
                                      ? AppColors.textGrey
                                      : AppColors.navy,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                child: Text(task.title),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: accent.withAlpha(28),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Text(task.subject,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: accent)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.schedule_rounded,
                                      size: 14, color: AppColors.textGrey),
                                  const SizedBox(width: 3),
                                  Text(_minutes(task.durationMin),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textGrey)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!done) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onFocus(task);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 9),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.play_arrow_rounded,
                                      size: 18, color: Colors.white),
                                  SizedBox(width: 2),
                                  Text('Start',
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
