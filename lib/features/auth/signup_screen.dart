import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/primary_button.dart';
import 'data/auth_service.dart';
import 'models/auth_user.dart';
import 'utils/validators.dart';
import 'widgets/auth_extras.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/google_button.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _agreed = false;
  bool _loading = false;
  bool _googleLoading = false;

  bool get _busy => _loading || _googleLoading;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
  }

  Future<void> _signUp() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      showAuthMessage(context, 'Please accept the Terms & Privacy Policy.');
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService.repo.signUp(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      _goHome();
    } on AuthException catch (e) {
      if (!mounted) return;
      showAuthMessage(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showAuthMessage(context, 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    setState(() => _googleLoading = true);
    try {
      await AuthService.repo.signInWithGoogle();
      if (!mounted) return;
      _goHome();
    } on AuthException catch (e) {
      if (!mounted) return;
      showAuthMessage(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showAuthMessage(context, 'Google sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        lightTop: true,
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AuthHeader(
                      titleDark: 'Create',
                      titleBlue: 'Account',
                      subtitle:
                          'Join WingLabs and start learning with AI today.',
                    ),
                    const SizedBox(height: 28),
                    AuthTextField(
                      controller: _name,
                      hint: 'Full Name',
                      icon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      validator: Validators.name,
                      onSubmitted: (_) => _emailFocus.requestFocus(),
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _email,
                      focusNode: _emailFocus,
                      hint: 'Email Address',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: Validators.email,
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      hint: 'Password',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: Validators.password,
                      onSubmitted: (_) => _confirmFocus.requestFocus(),
                    ),
                    PasswordStrengthBar(controller: _password),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _confirm,
                      focusNode: _confirmFocus,
                      hint: 'Confirm Password',
                      icon: Icons.lock_reset_rounded,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      validator: Validators.confirmPassword(() => _password.text),
                      onSubmitted: (_) => _signUp(),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AuthCheckbox(
                          value: _agreed,
                          onChanged: (v) => setState(() => _agreed = v),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Text.rich(
                              TextSpan(
                                text: 'I agree to the ',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: AppColors.textGrey,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Terms',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  TextSpan(text: ' & '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      text: 'Sign Up',
                      loading: _loading,
                      onPressed: _signUp,
                    ),
                    if (kShowGoogleLogin) ...[
                      const SizedBox(height: 26),
                      const OrDivider(text: 'or sign up with'),
                      const SizedBox(height: 20),
                      GoogleButton(
                        loading: _googleLoading,
                        onPressed: _busy ? null : _google,
                      ),
                    ],
                    const SizedBox(height: 28),
                    Center(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Already have an account?  ',
                            style: TextStyle(
                              fontSize: 15.5,
                              color: AppColors.textGrey,
                            ),
                          ),
                          GestureDetector(
                            onTap: _busy
                                ? null
                                : () => Navigator.of(context)
                                    .pushReplacementNamed(AppRoutes.login),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
