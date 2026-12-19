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
import 'widgets/forgot_password_sheet.dart';
import 'widgets/google_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _remember = true;
  bool _loading = false;
  bool _googleLoading = false;

  bool get _busy => _loading || _googleLoading;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await AuthService.repo.login(
        email: _email.text.trim(),
        password: _password.text,
        rememberMe: _remember,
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
    } catch (e) {
      if (!mounted) return;
      showAuthMessage(context, 'Google failed: $e');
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
                      titleDark: 'Welcome',
                      titleBlue: 'Back!',
                      subtitle: 'Continue your learning journey with WingLabs.',
                    ),
                    const SizedBox(height: 32),
                    AuthTextField(
                      controller: _email,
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
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      validator: Validators.password,
                      onSubmitted: (_) => _login(),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        AuthCheckbox(
                          value: _remember,
                          onChanged: (v) => setState(() => _remember = v),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => setState(() => _remember = !_remember),
                          child: Text(
                            'Remember Me',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => showForgotPasswordSheet(
                                    context,
                                    email: _email.text.trim(),
                                  ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      text: 'Login',
                      loading: _loading,
                      onPressed: _login,
                    ),
                    if (kShowGoogleLogin) ...[
                      const SizedBox(height: 26),
                      const OrDivider(),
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
                            "Don't have an account?  ",
                            style: TextStyle(
                              fontSize: 15.5,
                              color: AppColors.textGrey,
                            ),
                          ),
                          GestureDetector(
                            onTap: _busy
                                ? null
                                : () => Navigator.of(context)
                                    .pushReplacementNamed(AppRoutes.signup),
                            child: const Text(
                              'Sign Up',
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
