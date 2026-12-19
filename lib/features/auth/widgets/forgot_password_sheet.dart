import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/auth_service.dart';
import '../models/auth_user.dart';
import '../utils/validators.dart';
import 'auth_extras.dart';
import 'auth_text_field.dart';

/// Forgot password bottom sheet. Login screen se: showForgotPasswordSheet(context)
Future<void> showForgotPasswordSheet(BuildContext context, {String? email}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ForgotPasswordSheet(initialEmail: email),
  );
}

class _ForgotPasswordSheet extends StatefulWidget {
  final String? initialEmail;
  const _ForgotPasswordSheet({this.initialEmail});

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _token = TextEditingController();
  final _newPass = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _sent = false; // step 2: email chala gaya, ab token + naya password

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _newPass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      if (!_sent) {
        await AuthService.repo.sendPasswordReset(_email.text);
        if (!mounted) return;
        setState(() {
          _loading = false;
          _sent = true;
        });
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      await AuthService.repo.resetPassword(
        token: _token.text,
        newPassword: _newPass.text,
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          backgroundColor: AppColors.snack,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: const Text('Password reset! You can log in now.'),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAuthMessage(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAuthMessage(context, 'Something went wrong. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SingleChildScrollView(
          child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                _sent ? 'Check your email' : 'Forgot password?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _sent
                    ? 'If that email is registered, we sent a reset link. '
                        'Copy the token from the link (the part after "token=") '
                        'and paste it below with your new password.'
                    : "Enter your email and we'll send you a link to reset your password.",
                style: TextStyle(
                    fontSize: 15, height: 1.5, color: AppColors.textGrey),
              ),
              const SizedBox(height: 20),
              if (!_sent) ...[
                AuthTextField(
                  controller: _email,
                  hint: 'Email Address',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: Validators.email,
                  onSubmitted: (_) => _send(),
                ),
              ] else ...[
                AuthTextField(
                  controller: _token,
                  hint: 'Reset Token',
                  icon: Icons.key_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Paste the token from your email'
                      : null,
                ),
                const SizedBox(height: 14),
                AuthTextField(
                  controller: _newPass,
                  hint: 'New Password',
                  icon: Icons.lock_reset_rounded,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 14),
                AuthTextField(
                  controller: _confirm,
                  hint: 'Confirm New Password',
                  icon: Icons.verified_user_outlined,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: Validators.confirmPassword(() => _newPass.text),
                  onSubmitted: (_) => _send(),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                text: _sent ? 'Reset Password' : 'Send Reset Link',
                icon: _sent ? Icons.check_rounded : Icons.send_rounded,
                loading: _loading,
                onPressed: _send,
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
