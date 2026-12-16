import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';
import '../../../core/api/local_store.dart';

/// Study Lab ki shared settings (Roman Urdu on/off) - har screen yahi dekhti hai.
class LabPrefs {
  LabPrefs._();
  static final ValueNotifier<bool> urdu = ValueNotifier<bool>(false);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    urdu.value = (await LocalStore.getString('lab_urdu')) == '1';
  }

  static void setUrdu(bool v) {
    urdu.value = v;
    LocalStore.setString('lab_urdu', v ? '1' : '0');
  }
}

class LabRequest {
  final String mode;
  final String slug;
  final String text;
  final List<Map<String, String>> history;
  final bool urdu;

  const LabRequest({
    required this.mode,
    required this.slug,
    this.text = '',
    this.history = const [],
    this.urdu = false,
  });

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'course_slug': slug,
        'text': text.length > 6000 ? text.substring(0, 6000) : text,
        'history': history,
        'language': urdu ? 'roman_urdu' : 'english',
      };
}

class LabResult {
  final String text;
  final List<Map<String, String>> cards; // flashcards: {q, a}
  final Map<String, dynamic>? tree; // concept map: {title, branches:[{label, points}]}
  const LabResult(this.text, {this.cards = const [], this.tree});
}

class LabApi {
  LabApi._();

  /// Poora jawab ek saath (flashcards / concept map ke liye).
  static Future<LabResult> ask(LabRequest r) async {
    try {
      final data = await ApiClient.instance.post(
        '/ai/lab',
        body: r.toJson(),
        timeout: ApiConfig.aiTimeout,
      );
      if (data is! Map) {
        throw const ApiException('Unexpected reply from the server. Please try again.');
      }
      final m = Map<String, dynamic>.from(data);
      final cards = <Map<String, String>>[];
      final rawCards = m['cards'];
      if (rawCards is List) {
        for (final c in rawCards) {
          if (c is Map) cards.add({'q': '${c['q']}', 'a': '${c['a']}'});
        }
      }
      final rawTree = m['tree'];
      return LabResult(
        '${m['result'] ?? ''}',
        cards: cards,
        tree: rawTree is Map ? Map<String, dynamic>.from(rawTree) : null,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Something went wrong. Please try again.');
    }
  }

  /// Jawab tukron mein aata hai (typing effect). Agar streaming na chale
  /// (purana backend / proxy) to khud-ba-khud poora jawab ek saath le leta hai.
  static Stream<String> stream(LabRequest r) async* {
    var gotAny = false;
    try {
      await for (final line in ApiClient.instance.postLines(
        '/ai/lab/stream',
        body: r.toJson(),
        timeout: ApiConfig.aiTimeout,
      )) {
        if (line.trim().isEmpty) continue;
        Map<String, dynamic> m;
        try {
          m = Map<String, dynamic>.from(jsonDecode(line) as Map);
        } catch (_) {
          continue;
        }
        if (m['error'] != null) throw ApiException('${m['error']}');
        final t = m['t'];
        if (t is String && t.isNotEmpty) {
          gotAny = true;
          yield t;
        }
        if (m['done'] == true) return;
      }
    } on ApiException catch (e) {
      final oldBackend = e.statusCode == 404 || e.statusCode == 405;
      if (gotAny || !oldBackend) rethrow;
      final res = await ask(r);
      yield res.text;
    } on TimeoutException {
      if (!gotAny) {
        throw const ApiException(
            'The server took too long to respond. Please try again.', 408);
      }
    } catch (_) {
      if (gotAny) {
        throw const ApiException(
            'Connection lost while answering. Please try again.');
      }
      final res = await ask(r);
      yield res.text;
    }
  }
}
