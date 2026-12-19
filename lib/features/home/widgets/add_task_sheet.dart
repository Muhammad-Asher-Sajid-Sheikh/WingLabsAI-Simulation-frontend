import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voice_input.dart';
import '../models/home_models.dart';

/// Subjects / durations ki list - badalni ho to sirf yahan badlo.
const List<String> kStudySubjects = [
  'Aerodynamics',
  'Aircraft Performance',
  'Propulsion',
  'Flight Mechanics',
];
const List<int> kStudyDurations = [15, 30, 45, 60];

/// "Add task" bottom sheet. Cancel par null, Add par NewTaskInput return karta hai.
Future<NewTaskInput?> showAddTaskSheet(BuildContext context) {
  return showModalBottomSheet<NewTaskInput>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddTaskSheet(),
  );
}

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet();

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _title = TextEditingController();
  String _subject = kStudySubjects.first;
  int _duration = 30;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty;

  void _submit() {
    if (!_valid) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(NewTaskInput(
      title: _title.text.trim(),
      subject: _subject,
      durationMin: _duration,
    ));
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                Text('Add study task',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
                const SizedBox(height: 14),
                TextField(
                  controller: _title,
                  autofocus: true,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: 'e.g. Revise Bernoulli equation',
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
                const SizedBox(height: 14),
                Text('Subject',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.navy)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final s in kStudySubjects)
                      _chip(s, s == _subject, () => setState(() => _subject = s)),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Duration',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.navy)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final d in kStudyDurations)
                      _chip('$d min', d == _duration,
                          () => setState(() => _duration = d)),
                  ],
                ),
                const SizedBox(height: 18),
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
                    child: const Text('Add task',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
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
