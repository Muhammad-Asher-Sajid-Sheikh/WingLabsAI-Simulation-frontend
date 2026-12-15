import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/utils/validators.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../home/widgets/home_common.dart';
import '../data/profile_service.dart';
import '../models/profile_models.dart';
import 'profile_common.dart';

/// Change Password sheet. Kaamyabi par true return karta hai.
Future<bool?> showChangePasswordSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      // Keyboard ke upar uthne ke liye.
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: const SheetShell(child: _ChangePasswordBody()),
    ),
  );
}

class _ChangePasswordBody extends StatefulWidget {
  const _ChangePasswordBody();

  @override
  State<_ChangePasswordBody> createState() => _ChangePasswordBodyState();
}

class _ChangePasswordBodyState extends State<_ChangePasswordBody> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _newFocus = FocusNode();
  final _confirmFocus = FocusNode();
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _loading = true);
    try {
      await ProfileService.repo.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      );
      if (!mounted) return;
      navigator.pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.snack,
          content: Text('Password changed'),
        ));
    } on ProfileException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      profileSnack(context, e.message, error: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      profileSnack(context, 'Something went wrong. Please try again.',
          error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Change password', style: headingStyle(size: 21)),
          const SizedBox(height: 4),
          Text('Use at least 6 characters.',
              style: TextStyle(fontSize: 14.5, color: AppColors.textGrey)),
          const SizedBox(height: 18),
          AuthTextField(
            controller: _current,
            hint: 'Current Password',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: Validators.password,
            onSubmitted: (_) => _newFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _new,
            focusNode: _newFocus,
            hint: 'New Password',
            icon: Icons.lock_reset_rounded,
            isPassword: true,
            validator: Validators.password,
            onSubmitted: (_) => _confirmFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _confirm,
            focusNode: _confirmFocus,
            hint: 'Confirm New Password',
            icon: Icons.verified_user_outlined,
            isPassword: true,
            textInputAction: TextInputAction.done,
            validator: Validators.confirmPassword(() => _new.text),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            text: 'Update Password',
            icon: Icons.check_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
