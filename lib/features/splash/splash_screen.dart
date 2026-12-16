import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/data/auth_service.dart';
import '../profile/data/profile_service.dart';
import '../../core/widgets/background_blobs.dart';
import '../../core/widgets/wing_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _tagFade;
  late final Animation<double> _progress;
  late final Animation<double> _bottomFade;

  /// Saved theme (backend settings.theme) app start par lagao.
  Future<void> _loadSavedTheme() async {
    try {
      final st = await ProfileService.repo.getSettings();
      ThemeController.instance.setMode(st.theme);
    } catch (_) {/* default light */}
  }

  /// Saved login (token) check - splash chalte chalte background mein.
  /// Server 4 second mein na bole to wait nahi karte: token saved ho to Home
  /// kholo (wahan data baad mein load hota hai), warna Onboarding/Login.
  late final Future<bool> _session = AuthService.repo
      .restoreSession()
      .timeout(const Duration(seconds: 4),
          onTimeout: () => ApiClient.instance.hasToken);

  @override
  void initState() {
    super.initState();
    _loadSavedTheme();
    _session.ignore(); // login check abhi shuru karo
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _logoScale = Tween<double>(begin: 0.5, end: 1).animate(CurvedAnimation(
      parent: _c,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOutBack),
    ));
    _logoFade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.0, 0.25, curve: Curves.easeIn),
    );
    _titleFade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.25, 0.55, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _c,
      curve: const Interval(0.25, 0.55, curve: Curves.easeOutCubic),
    ));
    _tagFade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.45, 0.7, curve: Curves.easeOut),
    );
    _bottomFade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.3, 0.8, curve: Curves.easeOut),
    );
    _progress = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.45, 1.0, curve: Curves.easeInOut),
    );

    _c.forward().whenComplete(_goNext);
  }

  Future<void> _goNext() async {
    final loggedIn = await _session;
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
        loggedIn ? AppRoutes.home : AppRoutes.onboarding);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BackgroundBlobs(
        child: SafeArea(
          child: Stack(
            children: [
              // bottom decoration (books + cap)
              Positioned(
                bottom: 30,
                right: 24,
                child: FadeTransition(
                  opacity: _bottomFade,
                  child: Icon(
                    Icons.auto_stories_rounded,
                    size: 110,
                    color: Colors.white.withAlpha(230),
                  ),
                ),
              ),
              Positioned(
                bottom: 40,
                left: 24,
                child: FadeTransition(
                  opacity: _bottomFade,
                  child: Icon(
                    Icons.local_library_rounded,
                    size: 70,
                    color: AppColors.primary.withAlpha(40),
                  ),
                ),
              ),

              // center content
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: const WingLogoIcon(size: 110),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: const WingLogoText(fontSize: 46),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeTransition(
                      opacity: _tagFade,
                      child: Text(
                        AppStrings.tagline,
                        style: TextStyle(
                          fontSize: 17,
                          color: AppColors.textGrey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    FadeTransition(
                      opacity: _tagFade,
                      child: _ProgressBar(progress: _progress),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final Animation<double> progress;
  const _ProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 6,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          children: [
            Container(color: AppColors.softBlue),
            AnimatedBuilder(
              animation: progress,
              builder: (_, __) => FractionallySizedBox(
                widthFactor: progress.value,
                child: Container(
                  decoration:
                      const BoxDecoration(gradient: AppColors.brandGradient),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
