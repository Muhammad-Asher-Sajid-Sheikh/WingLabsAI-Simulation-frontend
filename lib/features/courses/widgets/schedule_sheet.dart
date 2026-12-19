import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voice_input.dart';
import '../../home/models/home_models.dart';
import '../../home/widgets/add_task_sheet.dart' show kStudyDurations;
import '../../home/widgets/home_common.dart';
import '../models/course_models.dart';

/// Study Planner mein daalne ke liye ek session (task + kis din).
class PlannedSlot {
  final NewTaskInput input;
  final DateTime date;
  const PlannedSlot(this.input, this.date);
}

/// "Add to study planner" sheet. Course ya kisi ek lesson ko planner mein
/// daalta hai. Course ke liye "next 3 lessons, ek din mein ek" bhi chun sakte ho.
/// Cancel par null, Add par slots ki list return hoti hai.
Future<List<PlannedSlot>?> showScheduleSheet(
  BuildContext context, {
  required Course course,
  CourseLesson? lesson,
  List<CourseLesson> upcoming = const [],
}) {
  return showModalBottomSheet<List<PlannedSlot>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _ScheduleSheet(course: course, lesson: lesson, upcoming: upcoming),
  );
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _fmt(DateTime d) => '${_months[d.month - 1]} ${d.day}';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _same(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _ScheduleSheet extends StatefulWidget {
  final Course course;
  final CourseLesson? lesson;
  final List<CourseLesson> upcoming;
  const _ScheduleSheet({
    required this.course,
    required this.lesson,
    required this.upcoming,
  });

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  late final TextEditingController _title;
  late DateTime _date;
  int _duration = 30;
  bool _multi = false;

  DateTime get _today => _dateOnly(DateTime.now());

  /// Course ke liye "next lessons" ka option tab dikhta hai jab 2+ lessons baaki hon.
  bool get _canMulti => widget.lesson == null && widget.upcoming.length >= 2;
  int get _multiCount => widget.upcoming.length < 3 ? widget.upcoming.length : 3;

  @override
  void initState() {
    super.initState();
    _date = _today;
    final l = widget.lesson;
    _title = TextEditingController(
        text: l != null
            ? 'Study: ${l.title}'
            : 'Study: ${widget.course.title}');
    if (l != null) {
      // lesson ke time se milta julta duration
      for (final d in kStudyDurations) {
        if (d >= l.durationMin) {
          _duration = d;
          break;
        }
        _duration = d;
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _valid => _multi || _title.text.trim().isNotEmpty;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = _dateOnly(picked));
  }

  void _submit() {
    if (!_valid) return;
    HapticFeedback.lightImpact();
    final c = widget.course;
    final slots = <PlannedSlot>[];
    if (_multi) {
      final lessons = widget.upcoming.take(_multiCount).toList();
      for (int i = 0; i < lessons.length; i++) {
        slots.add(PlannedSlot(
          NewTaskInput(
            title: 'Study: ${lessons[i].title}',
            subject: c.category,
            durationMin: _duration,
            courseId: c.id,
            lessonId: lessons[i].id,
          ),
          _date.add(Duration(days: i)),
        ));
      }
    } else {
      slots.add(PlannedSlot(
        NewTaskInput(
          title: _title.text.trim(),
          subject: c.category,
          durationMin: _duration,
          courseId: c.id,
          lessonId: widget.lesson?.id,
        ),
        _date,
      ));
    }
    Navigator.of(context).pop(slots);
  }

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? icon}) {
    return ChoiceChip(
      avatar: icon == null
          ? null
          : Icon(icon,
              size: 16, color: selected ? Colors.white : AppColors.primary),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.softBlue2,
      side: BorderSide.none,
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.primary,
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(t,
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.navy)),
      );

  @override
  Widget build(BuildContext context) {
    final tomorrow = _today.add(const Duration(days: 1));
    final isToday = _same(_date, _today);
    final isTomorrow = _same(_date, tomorrow);
    final lessonTarget = widget.lesson;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                          color: AppColors.softBlue2, shape: BoxShape.circle),
                      child: const Icon(Icons.event_available_rounded,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add to study planner',
                              style: headingStyle(size: 18)),
                          Text(
                            lessonTarget != null
                                ? lessonTarget.title
                                : widget.course.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textGrey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (_canMulti) ...[
                  _label('What to plan'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _chip('Single session', !_multi,
                          () => setState(() => _multi = false)),
                      _chip('Next $_multiCount lessons, 1 per day', _multi,
                          () => setState(() => _multi = true)),
                    ],
                  ),
                ],

                if (_multi) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softBlue2,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < _multiCount; i++)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 52,
                                  child: Text(
                                      _fmt(_date.add(Duration(days: i))),
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary)),
                                ),
                                Expanded(
                                  child: Text(widget.upcoming[i].title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.navy)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else ...[
                  _label('Task'),
                  TextField(
                    controller: _title,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: AppColors.navy),
                    decoration: InputDecoration(
                      counterText: '',
                      suffixIcon: VoiceMicButton(
                        controller: _title,
                        maxLength: 60,
                        onChanged: () {
                          if (mounted) setState(() {});
                        },
                      ),
                      filled: true,
                      fillColor: AppColors.softBlue2,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],

                _label(_multi ? 'Start from' : 'When'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _chip('Today', isToday, () => setState(() => _date = _today)),
                    _chip('Tomorrow', isTomorrow,
                        () => setState(() => _date = tomorrow)),
                    _chip(
                      (!isToday && !isTomorrow) ? _fmt(_date) : 'Pick date',
                      !isToday && !isTomorrow,
                      _pickDate,
                      icon: Icons.calendar_month_rounded,
                    ),
                  ],
                ),

                _label('Duration'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final d in kStudyDurations)
                      _chip('$d min', d == _duration,
                          () => setState(() => _duration = d)),
                  ],
                ),

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _valid ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.softBlue,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                    ),
                    child: Text(
                      _multi ? 'Add $_multiCount tasks' : 'Add to planner',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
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
