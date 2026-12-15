import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// App ka theme yahin se control hota hai.
/// mode: 'light' | 'dark' | 'system' (backend ki settings.theme se match).
///
/// Settings mein theme badalne par: ThemeController.instance.setMode('dark');
/// App start par saved value ke liye: ThemeController.instance.setMode(settings.theme);
class ThemeController extends ChangeNotifier with WidgetsBindingObserver {
  ThemeController._() {
    WidgetsBinding.instance.addObserver(this);
    _apply();
  }

  static final ThemeController instance = ThemeController._();

  String _mode = 'light';
  String get mode => _mode;

  ThemeMode get themeMode {
    switch (_mode) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  bool get isDark => AppColors.isDark;

  bool _resolveDark() {
    if (_mode == 'dark') return true;
    if (_mode == 'light') return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  void _apply() => AppColors.isDark = _resolveDark();

  void setMode(String mode) {
    if (mode != 'light' && mode != 'dark' && mode != 'system') return;
    _mode = mode;
    _apply();
    notifyListeners();
    _rebuildEverything();
  }

  /// Phone ka system theme badle (jab mode == system).
  @override
  void didChangePlatformBrightness() {
    if (_mode != 'system') return;
    final dark = _resolveDark();
    if (dark == AppColors.isDark) return;
    _apply();
    notifyListeners();
    _rebuildEverything();
  }

  /// AppColors global hain, isliye const widgets khud nahi badalte.
  /// Saare elements ko dobara build karwa dete hain (navigation stack safe rehta hai).
  void _rebuildEverything() {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return;
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    root.visitChildren(visit);
  }
}
