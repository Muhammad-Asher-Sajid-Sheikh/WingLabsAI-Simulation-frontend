import 'package:flutter/foundation.dart';
import '../../../core/api/api_config.dart';
import '../../home/data/home_service.dart';
import '../models/puzzle_models.dart';
import 'api_puzzle_repository.dart';
import 'mock_puzzle_repository.dart';
import 'puzzle_repository.dart';

/// Poori app mein puzzle yahin se: PuzzleService.today, PuzzleService.guess(...)
///
/// [today] ko Home card aur game screen dono sunte hain, isliye ek jagah
/// guess hone par dono foran update ho jate hain.
class PuzzleService {
  PuzzleService._();

  static final PuzzleRepository repo =
      ApiConfig.useMockData ? MockPuzzleRepository() : ApiPuzzleRepository();

  /// Aaj ka board (null = abhi load nahi hua).
  static final ValueNotifier<DailyPuzzle?> today = ValueNotifier(null);

  /// Aaj ka puzzle server se lo aur [today] update karo.
  static Future<DailyPuzzle> refresh() async {
    final p = await repo.getToday();
    today.value = p;
    return p;
  }

  /// Guess bhejo. Game khatam ho (points mile) to Home ke stats bhi taza hote hain.
  static Future<DailyPuzzle> guess(String word) async {
    final p = await repo.guess(word);
    today.value = p;
    if (p.isOver) HomeService.notifyChanged();
    return p;
  }

  /// Logout par: agle user ko purane user ka board na dikhe.
  static void reset() => today.value = null;
}
