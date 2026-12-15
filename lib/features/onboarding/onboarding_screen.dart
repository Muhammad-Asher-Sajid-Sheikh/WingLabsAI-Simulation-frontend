import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/wing_logo.dart';
import 'onboarding_data.dart';
import 'widgets/feature_chip.dart';
import 'widgets/onboarding_illustration.dart';
import 'widgets/page_dots.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == onboardPages.length - 1;

  void _goLogin() {
    // TODO: SharedPreferences mein "onboarding seen = true" save karna
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  void _next() {
    if (_isLast) {
      _goLogin();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // soft background shapes
          Positioned(
            top: -140,
            left: -120,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.softBlue2,
              ),
            ),
          ),
          Positioned(
            bottom: -170,
            right: -130,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.softBlue2,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // header: logo + skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 20, 0),
                  child: Row(
                    children: [
                      const WingLogoIcon(size: 34),
                      const SizedBox(width: 8),
                      const WingLogoText(fontSize: 24),
                      const Spacer(),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 250),
                        opacity: _isLast ? 0 : 1,
                        child: IgnorePointer(
                          ignoring: _isLast,
                          child: _SkipButton(onTap: _goLogin),
                        ),
                      ),
                    ],
                  ),
                ),
                // pages
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: onboardPages.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => _OnboardPage(data: onboardPages[i]),
                  ),
                ),
                // dots + button
                PageDots(count: onboardPages.length, current: _index),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: PrimaryButton(
                    text: _isLast ? 'Get Started' : 'Next',
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SkipButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softBlue2,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Skip',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardPage extends StatelessWidget {
  final OnboardPageData data;
  const _OnboardPage({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: OnboardingIllustration(
                centerIcon: data.centerIcon,
                floatingIcons: data.floatingIcons,
              ),
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 30,
                height: 1.18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                letterSpacing: -0.5,
              ),
              children: [
                TextSpan(text: data.titleStart),
                TextSpan(
                  text: data.titleHighlight,
                  style: const TextStyle(color: AppColors.primaryLight),
                ),
                TextSpan(text: data.titleEnd),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data.description,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: FeatureChip(feature: data.features[0])),
              const SizedBox(width: 10),
              Expanded(child: FeatureChip(feature: data.features[1])),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: FeatureChip(feature: data.features[2])),
              const SizedBox(width: 10),
              Expanded(child: FeatureChip(feature: data.features[3])),
            ],
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}
