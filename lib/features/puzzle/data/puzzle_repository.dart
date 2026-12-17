import '../models/puzzle_models.dart';

/// Daily Puzzle ka contract. UI sirf is interface se baat karta hai.
/// Errors ko PuzzleException mein convert karke throw karo.
abstract class PuzzleRepository {
  /// ENDPOINT: GET /puzzle/today
  /// Response: board ki halat (clues jo unlock hue, guesses, status...).
  /// Jawab (answer) sirf game khatam hone par aata hai.
  Future<DailyPuzzle> getToday();

  /// ENDPOINT: POST /puzzle/guess
  /// Body: { "guess": "STACK" }
  /// Response: /today jaisa + last_guess_correct, points_just_awarded.
  /// 422 = letters kam/zyada, 409 = guess dobara ya game khatam.
  Future<DailyPuzzle> guess(String word);

  /// ENDPOINT: GET /puzzle/stats
  Future<PuzzleStats> getStats();
}
