import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/widgets/home_common.dart';

/// Courses list ka level + sort filter.
class CourseFilter {
  /// null => saare levels
  final String? level;

  /// 'popular' | 'rating' | 'shortest'
  final String sort;

  const CourseFilter({this.level, this.sort = 'popular'});

  int get activeCount => (level != null ? 1 : 0) + (sort != 'popular' ? 1 : 0);
}

const List<String> kCourseLevels = ['Beginner', 'Intermediate', 'Advanced'];
const Map<String, String> kCourseSorts = {
  'popular': 'Most popular',
  'rating': 'Top rated',
  'shortest': 'Shortest first',
};

Future<CourseFilter?> showFilterSheet(
    BuildContext context, CourseFilter current) {
  return showModalBottomSheet<CourseFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  final CourseFilter initial;
  const _FilterSheet({required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _level = widget.initial.level;
  late String _sort = widget.initial.sort;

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
    return SheetShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Filter & sort', style: headingStyle(size: 19))),
              TextButton(
                onPressed: () => setState(() {
                  _level = null;
                  _sort = 'popular';
                }),
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Level',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _chip('All', _level == null, () => setState(() => _level = null)),
              for (final l in kCourseLevels)
                _chip(l, _level == l, () => setState(() => _level = l)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Sort by',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in kCourseSorts.entries)
                _chip(e.value, _sort == e.key, () => setState(() => _sort = e.key)),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pop(CourseFilter(level: _level, sort: _sort)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              child: const Text('Apply',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
