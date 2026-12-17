import '../../../core/api/api_client.dart';
import '../models/puzzle_models.dart';
import 'puzzle_repository.dart';

/// Asli backend se Daily Puzzle: GET /puzzle/today, POST /puzzle/guess, GET /puzzle/stats.
class ApiPuzzleRepository implements PuzzleRepository {
  final ApiClient _api = ApiClient.instance;

  @override
  Future<DailyPuzzle> getToday() async {
    try {
      final r = await _api.get('/puzzle/today');
      return DailyPuzzle.fromJson(Map<String, dynamic>.from(r as Map));
    } on ApiException catch (e) {
      throw PuzzleException(e.message, e.statusCode);
    }
  }

  @override
  Future<DailyPuzzle> guess(String word) async {
    try {
      final r = await _api.post('/puzzle/guess', body: {'guess': word});
      return DailyPuzzle.fromJson(Map<String, dynamic>.from(r as Map));
    } on ApiException catch (e) {
      throw PuzzleException(e.message, e.statusCode);
    }
  }

  @override
  Future<PuzzleStats> getStats() async {
    try {
      final r = await _api.get('/puzzle/stats');
      return PuzzleStats.fromJson(Map<String, dynamic>.from(r as Map));
    } on ApiException catch (e) {
      throw PuzzleException(e.message, e.statusCode);
    }
  }
}
