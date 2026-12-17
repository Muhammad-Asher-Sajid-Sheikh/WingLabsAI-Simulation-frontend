import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/background_blobs.dart';
import '../../auth/data/auth_service.dart';
import '../../puzzle/data/puzzle_service.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_interactive.dart';

/// Profile ke saare screens ke common helpers: sub-page dhancha, card,
/// tile, input style, confirm dialog, logout.

const Color kDanger = Color(0xFFE5484D);

/// Edit Profile / Settings / About ka common dhancha:
/// background + back button + title + scroll.
class SubPageScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  /// Neeche chipka hua (scroll nahi hota) - jaise Save button.
  final Widget? bottom;

  const SubPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        lightTop: true,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Pressable(
                      scale: 0.92,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.softBlue, width: 1.2),
                        ),
                        child: Icon(Icons.arrow_back_rounded,
                            color: AppColors.navy),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: headingStyle(
                              size: 22, weight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  child: child,
                ),
              ),
              if (bottom != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Safed card jisme tiles divider ke sath aate hain.
class SettingsCard extends StatelessWidget {
  final List<Widget> children;
  final Color? borderColor;
  final Color? color;
  const SettingsCard(
      {super.key, required this.children, this.borderColor, this.color});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(Divider(
            height: 1,
            thickness: 1,
            indent: 64,
            endIndent: 16,
            color: AppColors.softBlue.withAlpha(150)));
      }
      items.add(children[i]);
    }
    return Container(
      decoration: cardDeco().copyWith(
        color: color,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: items),
    );
  }
}

/// Settings / menu ki ek row. [trailing] na do to > arrow aata hai
/// (onTap ho to).
class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? kDanger : AppColors.primary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: danger ? kDanger.withAlpha(24) : AppColors.softBlue2,
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: danger ? kDanger : AppColors.navy)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textGrey)),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right_rounded,
                  color: danger ? kDanger : AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}

/// Chhota grey label (jaise "v1.0.0") tile ke right par.
class TileBadge extends StatelessWidget {
  final String text;
  const TileBadge(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary)),
    );
  }
}

/// Forms ke input ka style (Login jaisa: safed, gol, neeli border).
InputDecoration profileInputDecoration({String? hint, IconData? icon}) {
  OutlineInputBorder b(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.textGrey.withAlpha(170)),
    prefixIcon: icon == null
        ? null
        : Icon(icon, color: AppColors.textGrey, size: 22),
    filled: true,
    fillColor: AppColors.surface,
    counterStyle: TextStyle(color: AppColors.textGrey),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: b(AppColors.softBlue),
    disabledBorder: b(AppColors.softBlue),
    focusedBorder: b(AppColors.primary, 1.8),
    errorBorder: b(kDanger),
    focusedErrorBorder: b(kDanger, 1.8),
    errorStyle: const TextStyle(color: kDanger, fontSize: 12.5),
  );
}

/// Field ke upar ka chhota label.
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text,
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.navy)),
    );
  }
}

/// "Are you sure?" dialog. Confirm par true return karta hai.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  String cancelText = 'Cancel',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: headingStyle(size: 20)),
      content: Text(message,
          style: TextStyle(
              fontSize: 15, height: 1.45, color: AppColors.textGrey)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelText,
              style: TextStyle(
                  color: AppColors.textGrey, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmText,
              style: TextStyle(
                  color: danger ? kDanger : AppColors.primary,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Logout (confirm ke baad). Profile tab aur Settings dono yahi use karte hain.
Future<void> confirmAndLogout(BuildContext context) async {
  final ok = await confirmDialog(
    context,
    title: 'Log out?',
    message: 'You will need to log in again to continue learning.',
    confirmText: 'Log Out',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  HapticFeedback.mediumImpact();
  await AuthService.repo.logout();
  PuzzleService.reset();
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true)
      .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
}

void profileSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? kDanger : AppColors.snack,
      content: Text(msg),
    ));
}

/// Option chunne ki sheet (dropdown ki jagah). Chuni hui value return karta
/// hai, cancel par null. Agar [current] list mein na ho to wo bhi upar dikhti hai.
Future<String?> showOptionPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  required String current,
}) {
  final items = [
    if (current.isNotEmpty && !options.contains(current)) current,
    ...options,
  ];
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SheetShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: headingStyle(size: 20)),
          const SizedBox(height: 10),
          for (final o in items)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(ctx).pop(o),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(o,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: o == current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: o == current
                                  ? AppColors.primary
                                  : AppColors.navy)),
                    ),
                    if (o == current)
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Input jaisa dikhne wala tap-to-pick field (Degree, Semester...).
class PickerField extends StatelessWidget {
  final IconData icon;
  final String value;
  final String placeholder;
  final VoidCallback onTap;

  const PickerField({
    super.key,
    required this.icon,
    required this.value,
    required this.onTap,
    this.placeholder = 'Select',
  });

  @override
  Widget build(BuildContext context) {
    final empty = value.isEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.softBlue, width: 1.2),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textGrey, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(empty ? placeholder : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: empty
                          ? AppColors.textGrey.withAlpha(170)
                          : AppColors.navy)),
            ),
            Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}
