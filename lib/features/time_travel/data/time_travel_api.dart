import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';

typedef Json = Map<String, dynamic>;

/// Backend: /simulation/time-travel/*  (errors ApiException ban kar aate hain)
class TimeTravelApi {
  TimeTravelApi._();
  static const _base = '/simulation/time-travel';
  static final _api = ApiClient.instance;

  static List<Json> _list(dynamic d) =>
      (d as List).map((e) => Json.from(e as Map)).toList();

  static Future<List<Json>> topics() async =>
      _list(await _api.get('$_base/topics'));

  static Future<Json> start(String topic) async => Json.from(
      await _api.post('$_base/start', body: {'topic': topic}) as Map);

  static Future<Json> submit(
    int sessionId,
    String answer,
    bool urdu, [
    String inputMode = 'text',
  ]) async =>
      Json.from(await _api.post(
        '$_base/sessions/$sessionId/attempts',
        body: {
          'answer': answer,
          'language': urdu ? 'roman_urdu' : 'english',
          'input_mode': inputMode,
        },
        timeout: ApiConfig.aiTimeout,
      ) as Map);

  static Future<List<Json>> history() async =>
      _list(await _api.get('$_base/attempts'));
}
