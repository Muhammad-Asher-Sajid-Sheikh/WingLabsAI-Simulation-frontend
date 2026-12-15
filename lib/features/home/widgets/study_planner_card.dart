import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../models/home_models.dart';
import 'home_common.dart';
import 'home_effects.dart';
import 'home_interactive.dart';

enum _Filter { all, todo, done }

/// Home ka Study Planner: aaj ke tasks.
/// - tick: [onToggle]   - left swipe: [onDelete]   - "+": [onAdd]
/// - time chip dabao: [onFocus] (focus timer)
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

  Widget _chip(String label, int count, _Filter f) {
    final sel = _filter == f;
    return GestureDetector(
      onTap: () {
        if (_filter == f) return;
        HapticFeedback.selectionClick();
        setState(() => _filter = f);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? AppColors.primary : AppColors.softBlue2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text('$label  $count',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: sel ? Colors.white : AppColors.primary)),
      ),
    );
  }

  String _emptyText(int total) {
    if (total == 0) return 'No tasks for today. Tap + to plan your study.';
    if (_filter == _Filter.todo) return 'All caught up! 🎉';
    return 'Nothing done yet. You can do it!';
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    final doneCount = _doneCount(tasks);
    final total = tasks.length;
    final value = total == 0 ? 0.0 : doneCount / total;

    final visible = tasks.where((t) {
      if (_filter == _Filter.todo) return !t.done;
      if (_filter == _Filter.done) return t.done;
      return true;
    }).toList();

    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBubble(Icons.event_note_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Today's plan",
                            style: headingStyle(size: 16.5)),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.centerLeft,
                            children: [...previous, if (current != null) current],
                          ),
                          child: Text(
                              total > 0 && doneCount == total
                                  ? 'All done, great work! 🎉'
                                  : '$doneCount of $total tasks done',
                              key: ValueKey('$doneCount/$total'),
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textGrey)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onAdd,
                    tooltip: 'Add task',
                    icon: const Icon(Icons.add_circle_rounded,
                        color: AppColors.primary, size: 30),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedProgressBar(value: value),
              if (total > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    _chip('All', total, _Filter.all),
                    const SizedBox(width: 8),
                    _chip('To do', total - doneCount, _Filter.todo),
                    const SizedBox(width: 8),
                    _chip('Done', doneCount, _Filter.done),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: visible.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(_emptyText(total),
                              style:
                                  TextStyle(color: AppColors.textGrey)),
                        ),
                      )
                    : Column(
                        children: [
                          for (final t in visible)
                            Dismissible(
                              key: ValueKey(t.id),
                              direction: DismissDirection.endToStart,
                              onDismissed: (_) => widget.onDelete(t),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5484D),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.delete_outline_rounded,
                                    color: Colors.white),
                              ),
                              child: FadeSlideIn(
                                child: Container(
                                  color: AppColors.surface,
                                  child: _TaskRow(
                                    task: t,
                                    onToggle: widget.onToggle,
                                    onFocus: widget.onFocus,
                                  ),
                                ),
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.only(top: 2, bottom: 6),
                            child: Text(
                                'Swipe left to delete · Tap the timer to focus',
                                style: TextStyle(
                                    fontSize: 11.5, color: AppColors.textGrey)),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: ConfettiOverlay(trigger: _burst),
          ),
        ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  final StudyTask task;
  final void Function(StudyTask task, bool done) onToggle;
  final void Function(StudyTask task) onFocus;
  const _TaskRow({
    required this.task,
    required this.onToggle,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    final done = task.done;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onToggle(task, !done),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.primary : Colors.transparent,
                border: Border.all(
                    color: done ? AppColors.primary : AppColors.softBlue,
                    width: 2),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.elasticOut,
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: done
                    ? const Icon(Icons.check_rounded,
                        key: ValueKey('on'), size: 17, color: Colors.white)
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: done ? AppColors.textGrey : AppColors.navy,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                    child: Text(task.title),
                  ),
                  Text(task.subject,
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textGrey)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: done ? null : () => onFocus(task),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: done ? AppColors.softBlue2 : AppColors.softBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14,
                        color: done ? AppColors.textGrey : AppColors.primary),
                    const SizedBox(width: 4),
                    Text('${task.durationMin} min',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color:
                                done ? AppColors.textGrey : AppColors.primary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
