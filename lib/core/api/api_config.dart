import 'package:flutter/foundation.dart';

/// Backend ka address aur switches. Sirf yahan badalna hai.
///
/// Run karne ke tareeqe:
///  * Android emulator   : kuch nahi karna (10.0.2.2 khud lag jata hai)
///  * iOS simulator / web: kuch nahi karna (localhost)
///  * Asli phone         : PC ka IP do aur backend ko --host 0.0.0.0 se chalao
///      flutter run --dart-define=API_BASE=http://192.168.1.10:8000/api/v1
///  * Backend ke bina (dummy data): flutter run --dart-define=USE_MOCK=true
class ApiConfig {
  ApiConfig._();

  /// true => saari app purane dummy (mock) data par chalti hai.
  static const bool useMockData = bool.fromEnvironment('USE_MOCK');

  static const String _override = String.fromEnvironment('API_BASE');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    // 127.0.0.1: Windows par 'localhost' pehle IPv6 try karta hai (dheema).
    if (!kIsWeb) return 'http://127.0.0.1:8000/api/v1';
    return 'http://localhost:8000/api/v1';
  }

  static const Duration timeout = Duration(seconds: 30);

  /// AI endpoints (Gemini) aur quiz start mein kuch seconds lag sakte hain.
  static const Duration aiTimeout = Duration(seconds: 90);
}
