import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import 'home_interactive.dart';

/// Home ke chhote common helpers: card decoration, section title,
/// stat card, loading skeleton, error view.

/// Home ke headings ka font (Poppins). Font badalna ho to sirf yahan badlo.
TextStyle headingStyle({
  double size = 21,
  Color? color,
  FontWeight weight = FontWeight.w700,
  double? height,
  double? letterSpacing,
}) =>
    GoogleFonts.poppins(
      fontSize: size,
      color: color ?? AppColors.navy,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );

BoxDecoration cardDeco() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.softBlue, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withAlpha(14),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    );

void showSoon(BuildContext context, String what) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what — coming soon')));
}

/// Backend course ke saath icon ka naam bhejta hai ('wing', 'engine'...).
/// Naya icon chahiye to sirf yahan case add karo.
IconData iconForKey(String key) {
  switch (key) {
    case 'wing':
      return Icons.flight_rounded;
    case 'engine':
      return Icons.engineering_rounded;
    case 'rocket':
      return Icons.rocket_launch_rounded;
    case 'compass':
      return Icons.explore_outlined;
    case 'air':
      return Icons.air_rounded;
    case 'speed':
      return Icons.speed_rounded;
    case 'structures':
      return Icons.construction_rounded;
    case 'avionics':
      return Icons.settings_input_antenna_rounded;
    case 'drone':
      return Icons.toys_rounded;
    case 'rotor':
      return Icons.autorenew_rounded;
    case 'cfd':
      return Icons.waves_rounded;
    case 'code':
      return Icons.code_rounded;
    case 'jet':
      return Icons.flight_takeoff_rounded;
    case 'fire':
      return Icons.local_fire_department_rounded;
    case 'quiz':
      return Icons.checklist_rounded;
    case 'calendar':
      return Icons.event_available_rounded;
    case 'trophy':
      return Icons.emoji_events_rounded;
    default:
      return Icons.menu_book_rounded;
  }
}

IconData iconForPlanType(String type) {
  switch (type) {
    case 'notes':
      return Icons.description_outlined;
    case 'quiz':
      return Icons.checklist_rounded;
    case 'practice':
      return Icons.calculate_outlined;
    default:
      return Icons.menu_book_outlined;
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text, style: headingStyle(size: 20)),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Row(
              children: [
                Text(action!,
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary)),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.primary, size: 20),
              ],
            ),
          ),
      ],
    );
  }
}

class IconBubble extends StatelessWidget {
  final IconData icon;
  const IconBubble(this.icon, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
          shape: BoxShape.circle, color: AppColors.softBlue2),
      child: Icon(icon, color: AppColors.primary, size: 22),
    );
  }
}

TextStyle get _valueStyle => headingStyle(size: 20);

class StatCard extends StatelessWidget {
  final Widget leading;
  final String value;
  final String label;

  /// Agar diya ho to number 0 se is tak ginta hua dikhta hai ([suffix] jaise '%').
  final int? countTo;
  final String suffix;
  const StatCard(
      {super.key,
      required this.leading,
      required this.value,
      required this.label,
      this.countTo,
      this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: cardDeco(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              leading,
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: countTo != null
                      ? AnimatedCountText(
                          value: countTo!, suffix: suffix, style: _valueStyle)
                      : Text(value, style: _valueStyle),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(label,
              maxLines: 1,
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
        ],
      ),
    );
  }
}

/// Data load hote waqt dikhne wala placeholder box.
class SkeletonBox extends StatelessWidget {
  final double height;
  final double radius;
  const SkeletonBox({super.key, required this.height, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.softBlue.withAlpha(150),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Error aane par message + Retry button.
class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded,
              size: 40, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.textGrey)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}


/// Bottom sheets ka common dhancha: handle + safe area + scroll.
class SheetShell extends StatelessWidget {
  final Widget child;
  const SheetShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 18),
            Flexible(child: SingleChildScrollView(child: child)),
          ],
        ),
      ),
    );
  }
}
