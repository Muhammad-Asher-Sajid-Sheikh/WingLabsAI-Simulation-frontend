import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'local_store.dart';

/// Backend ka koi bhi error. `message` user ko dikhane layak hota hai.
/// Har repository isko apni exception (AuthException, HomeException...)
/// mein badal deti hai.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Saari HTTP calls yahin se hoti hain: token lagana, JSON, errors.
/// Repositories sirf `ApiClient.instance.get('/courses')` jaisa likhti hain.
/// Debug build mein error ke saath address bhi dikhao (masla foran samajh aaye).
String _where() => kDebugMode ? '\n(${ApiConfig.baseUrl})' : '';

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _tokenKey = 'auth_token';

  String? _token;

  /// Logged-in user ki id (local data ko user ke hisaab se alag rakhne ke liye).
  String? userId;

  /// Aik hi client: connection dobara use hota hai (har request tez).
  final http.Client _http = http.Client();

  /// GET cache: screens badalne par wahi data dobara download nahi hota.
  static const _ttl = Duration(seconds: 60);
  final Map<String, (DateTime, Future<dynamic>)> _cache = {};

  void clearCache() => _cache.clear();

  bool get hasToken => _token != null && _token!.isNotEmpty;

  /// App start par saved token padho.
  Future<void> loadToken() async {
    _token = await LocalStore.getString(_tokenKey);
  }

  /// [persist] false ho (Remember me band) to token sirf memory mein rehta hai.
  Future<void> setToken(String? token, {bool persist = true}) async {
    _token = token;
    clearCache();
    if (token == null) {
      userId = null;
      await LocalStore.remove(_tokenKey);
    } else if (persist) {
      await LocalStore.setString(_tokenKey, token);
    } else {
      await LocalStore.remove(_tokenKey);
    }
  }

  Future<dynamic> get(String path,
      {Map<String, String>? query, Duration? timeout}) {
    final key = '$path?${query ?? ''}';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < _ttl) return hit.$2;
    final f = _getWithRetry(path, query, timeout);
    final entry = (DateTime.now(), f);
    _cache[key] = entry;
    f.then((_) {}, onError: (_) {
      if (_cache[key] == entry) _cache.remove(key); // error cache nahi hota
    });
    return f;
  }

  /// GET dobara bhejna safe hai: network atakne par aik baar aur try.
  Future<dynamic> _getWithRetry(
      String path, Map<String, String>? query, Duration? timeout) async {
    try {
      return await _send('GET', path, query: query, timeout: timeout);
    } on ApiException catch (e) {
      if (e.statusCode != null) rethrow; // server ne jawab diya tha
      return _send('GET', path, query: query, timeout: timeout);
    }
  }

  /// File (jaise certificate PDF) download: token ke saath raw bytes lautata hai.
  Future<List<int>> getBytes(String path, {Duration? timeout}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    http.Response res;
    try {
      final req = http.Request('GET', uri);
      if (hasToken) req.headers['Authorization'] = 'Bearer $_token';
      final streamed = await _http.send(req).timeout(timeout ?? ApiConfig.timeout);
      res = await http.Response.fromStream(streamed)
          .timeout(timeout ?? ApiConfig.timeout);
    } on TimeoutException {
      // 408: GET dobara retry nahi hota (warna wait double ho jata hai).
      throw ApiException(
          'The server took too long to respond. Please try again.${_where()}',
          408);
    } catch (_) {
      throw ApiException(
          'Cannot reach the server. Check your internet and that the backend is running.${_where()}');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return res.bodyBytes;
    throw ApiException(
        'Could not download the file (error ${res.statusCode}).',
        res.statusCode);
  }

  Future<dynamic> post(String path, {Object? body, Duration? timeout}) =>
      _send('POST', path, body: body, timeout: timeout);

  /// Streaming POST: lines of the reply arrive WHILE the server is still writing
  /// (AI answers appear word by word, no waiting for the full answer).
  /// Errors are thrown as [ApiException], same as [post].
  Stream<String> postLines(String path,
      {Object? body, Duration? timeout}) async* {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = http.Request('POST', uri)
      ..headers['Accept'] = 'application/x-ndjson'
      ..headers['Content-Type'] = 'application/json';
    if (hasToken) req.headers['Authorization'] = 'Bearer $_token';
    if (body != null) req.body = jsonEncode(body);

    http.StreamedResponse res;
    try {
      res = await _http.send(req).timeout(timeout ?? ApiConfig.timeout);
    } on TimeoutException {
      throw ApiException(
          'The server took too long to respond. Please try again.${_where()}',
          408);
    } catch (_) {
      throw ApiException(
          'Cannot reach the server. Check your internet and that the backend is running.${_where()}');
    }

    final code = res.statusCode;
    if (code < 200 || code >= 300) {
      dynamic data;
      try {
        data = jsonDecode(utf8.decode(await res.stream.toBytes()));
      } catch (_) {
        data = null;
      }
      if (code == 401 && hasToken && !path.startsWith('/auth/')) {
        await setToken(null);
        throw ApiException(
            'Your session has expired. Please log in again.', code);
      }
      if (code == 429) {
        throw ApiException(
            'You are going too fast. Please wait a minute and try again.',
            code);
      }
      if (code == 503) {
        throw ApiException(
            'The AI service is busy right now. Please try again in a moment.',
            code);
      }
      throw ApiException(_detail(data, code), code);
    }

    yield* res.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .timeout(const Duration(seconds: 45));
  }

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Duration? timeout,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: query);

    http.Response res;
    try {
      final req = http.Request(method, uri)
        ..headers['Accept'] = 'application/json';
      if (hasToken) req.headers['Authorization'] = 'Bearer $_token';
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(body);
      }
      final streamed = await _http.send(req).timeout(timeout ?? ApiConfig.timeout);
      res = await http.Response.fromStream(streamed)
          .timeout(timeout ?? ApiConfig.timeout);
    } on TimeoutException {
      // 408: GET dobara retry nahi hota (warna wait double ho jata hai).
      throw ApiException(
          'The server took too long to respond. Please try again.${_where()}',
          408);
    } catch (_) {
      throw ApiException(
          'Cannot reach the server. Check your internet and that the backend is running.${_where()}');
    }

    dynamic data;
    final text = utf8.decode(res.bodyBytes);
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }

    final code = res.statusCode;
    // Data badla (enroll, lesson read, quiz...) to purana cache hata do.
    if (method != 'GET' && !path.startsWith('/ai/')) clearCache();
    if (code >= 200 && code < 300) return data;

    if (code == 401 && hasToken && !path.startsWith('/auth/')) {
      await setToken(null);
      throw ApiException('Your session has expired. Please log in again.', code);
    }
    if (code == 429) {
      throw ApiException(
          'You are going too fast. Please wait a minute and try again.', code);
    }
    if (code == 503) {
      throw ApiException(
          'The AI service is busy right now. Please try again in a moment.',
          code);
    }
    throw ApiException(_detail(data, code), code);
  }

  /// Backend ke errors {"detail": "..."} ya validation list hote hain.
  String _detail(dynamic data, int code) {
    if (data is Map) {
      final d = data['detail'];
      if (d is String && d.isNotEmpty) return d;
      if (d is List && d.isNotEmpty && d.first is Map) {
        final m = d.first as Map;
        final loc = m['loc'];
        final field = (loc is List && loc.isNotEmpty) ? '${loc.last}' : '';
        final msg = '${m['msg'] ?? 'Invalid value'}';
        return field.isEmpty ? msg : '$field: $msg';
      }
    }
    return 'Something went wrong (error $code). Please try again.';
  }
}
