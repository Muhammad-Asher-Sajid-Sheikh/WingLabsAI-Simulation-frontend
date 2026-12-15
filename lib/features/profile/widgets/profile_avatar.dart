import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/widgets/home_common.dart';

/// Avatar ka ek preset: key backend ko jata hai, baaki sirf UI hai.
class AvatarPreset {
  final String key;
  final IconData? icon; // null => naam ka pehla harf
  final List<Color> colors;
  const AvatarPreset(this.key, this.icon, this.colors);
}

/// Naya avatar chahiye to sirf yahan ek line add karo.
const List<AvatarPreset> kAvatarPresets = [
  AvatarPreset('initial', null, [AppColors.primaryLight, AppColors.primary]),
  AvatarPreset('plane', Icons.flight_rounded,
      [Color(0xFF38BDF8), Color(0xFF0F5BD8)]),
  AvatarPreset('rocket', Icons.rocket_launch_rounded,
      [Color(0xFF8B5CF6), Color(0xFF4C1D95)]),
  AvatarPreset(
      'star', Icons.star_rounded, [Color(0xFFFFB347), Color(0xFFF2711C)]),
  AvatarPreset(
      'bolt', Icons.bolt_rounded, [Color(0xFF2DD4BF), Color(0xFF0F766E)]),
  AvatarPreset(
      'school', Icons.school_rounded, [Color(0xFF3B4F8F), Color(0xFF0B1B3F)]),
  AvatarPreset(
      'air', Icons.air_rounded, [Color(0xFF4ADE80), Color(0xFF15803D)]),
];

AvatarPreset presetFor(String key) => kAvatarPresets.firstWhere(
      (p) => p.key == key,
      orElse: () => kAvatarPresets.first,
    );

/// Gol avatar (gradient + icon ya naam ka pehla harf).
class ProfileAvatar extends StatelessWidget {
  final String name;
  final String avatarKey;
  final double size;
  final Color? borderColor;

  const ProfileAvatar({
    super.key,
    required this.name,
    required this.avatarKey,
    this.size = 100,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = presetFor(avatarKey);
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'L';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.colors,
        ),
        border: Border.all(color: borderColor ?? AppColors.surface, width: size * 0.05),
        boxShadow: [
          BoxShadow(
            color: p.colors.last.withAlpha(80),
            blurRadius: size * 0.2,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: p.icon == null
          ? Text(initial,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.44,
                  fontWeight: FontWeight.w800))
          : Icon(p.icon, color: Colors.white, size: size * 0.46),
    );
  }
}

/// Avatar chunne ki sheet. Chuna hua key return karta hai (cancel par null).
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String name,
  required String current,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetShell(
      child: _AvatarPickerBody(name: name, current: current),
    ),
  );
}

class _AvatarPickerBody extends StatefulWidget {
  final String name;
  final String current;
  const _AvatarPickerBody({required this.name, required this.current});

  @override
  State<_AvatarPickerBody> createState() => _AvatarPickerBodyState();
}

class _AvatarPickerBodyState extends State<_AvatarPickerBody> {
  late String _selected = widget.current;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Choose your avatar', style: headingStyle(size: 21)),
        const SizedBox(height: 4),
        Text('Pick the look you like. You can change it anytime.',
            style: TextStyle(fontSize: 14.5, color: AppColors.textGrey)),
        const SizedBox(height: 20),
        Center(
          child: ProfileAvatar(
              name: widget.name, avatarKey: _selected, size: 104),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final p in kAvatarPresets)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selected = p.key);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _selected == p.key
                          ? AppColors.primary
                          : Colors.transparent,
                      width: 2.4,
                    ),
                  ),
                  child: ProfileAvatar(
                      name: widget.name, avatarKey: p.key, size: 52),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26)),
            ),
            onPressed: () => Navigator.of(context).pop(_selected),
            child: const Text('Save Avatar',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
