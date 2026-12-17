/// Daily Puzzle ke models. Field names backend ke /puzzle/* JSON se match karte hain.

/// Aik guess ki row: har letter 'correct' (sahi jagah), 'present' (word mein
/// hai magar aur jagah) ya 'absent'. [square] share text ka emoji hai.
class GuessRow {
  final String guess;
  final List<String> letters;
  final String square;

  const GuessRow(
      {required this.guess, required this.letters, required this.square});

  factory GuessRow.fromJson(Map<String, dynamic> j) => GuessRow(
        guess: (j['guess'] as String?) ?? '',
        letters: ((j['letters'] as List?) ?? const [])
            .map((e) => '$e')
            .toList(),
        square: (j['square'] as String?) ?? '🟥',
      );
}

class DailyPuzzle {
  final String date;
  final int number;
  final String category;
  final int length;

  /// Sahi jagah mil chuke letters; null = abhi blank.
  final List<String?> revealed;

  /// Sirf wo clues jo unlock ho chuke hain.
  final List<String> clues;
  final int totalClues;
  final List<GuessRow> guesses;
  final int maxGuesses;
  final int guessesLeft;

  /// 'playing' | 'won' | 'lost'
  final String status;
  final int pointsAwarded;
  final int potentialPoints;
  final String? answer;
  final String? shareText;

  /// Sirf /guess ke jawab mein: akhri guess sahi tha? kitne points mile?
  final bool? lastGuessCorrect;
  final int pointsJustAwarded;
  final int? totalPoints;
  final int? currentStreak;

  /// Agle puzzle tak ka countdown (phone par is waqt se ginta hai).
  final DateTime nextAt;

  const DailyPuzzle({
    required this.date,
    required this.number,
    required this.category,
    required this.length,
    required this.revealed,
    required this.clues,
    required this.totalClues,
    required this.guesses,
    required this.maxGuesses,
    required this.guessesLeft,
    required this.status,
    required this.pointsAwarded,
    required this.potentialPoints,
    required this.nextAt,
    this.answer,
    this.shareText,
    this.lastGuessCorrect,
    this.pointsJustAwarded = 0,
    this.totalPoints,
    this.currentStreak,
  });

  bool get isOver => status != 'playing';
  bool get isWon => status == 'won';
  bool get hasStarted => guesses.isNotEmpty;

  Duration get untilNext {
    final d = nextAt.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  factory DailyPuzzle.fromJson(Map<String, dynamic> j) {
    final secs = (j['seconds_until_next'] as num?)?.toInt() ?? 3600;
    return DailyPuzzle(
      date: (j['puzzle_date'] as String?) ?? '',
      number: (j['puzzle_number'] as num?)?.toInt() ?? 0,
      category: (j['category'] as String?) ?? '',
      length: (j['length'] as num?)?.toInt() ?? 0,
      revealed:
          ((j['revealed'] as List?) ?? const []).map((e) => e as String?).toList(),
      clues: ((j['clues'] as List?) ?? const []).map((e) => '$e').toList(),
      totalClues: (j['total_clues'] as num?)?.toInt() ?? 4,
      guesses: ((j['guesses'] as List?) ?? const [])
          .map((e) => GuessRow.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      maxGuesses: (j['max_guesses'] as num?)?.toInt() ?? 6,
      guessesLeft: (j['guesses_left'] as num?)?.toInt() ?? 0,
      status: (j['status'] as String?) ?? 'playing',
      pointsAwarded: (j['points_awarded'] as num?)?.toInt() ?? 0,
      potentialPoints: (j['potential_points'] as num?)?.toInt() ?? 0,
      answer: j['answer'] as String?,
      shareText: j['share_text'] as String?,
      lastGuessCorrect: j['last_guess_correct'] as bool?,
      pointsJustAwarded: (j['points_just_awarded'] as num?)?.toInt() ?? 0,
      totalPoints: (j['total_points'] as num?)?.toInt(),
      currentStreak: (j['current_streak'] as num?)?.toInt(),
      nextAt: DateTime.now().add(Duration(seconds: secs)),
    );
  }
}

class PuzzleStats {
  final int played;
  final int won;
  final int winRate;
  final int currentStreak;
  final int bestStreak;

  /// '1'..'6' -> kitni baar itne guesses mein hal kiya.
  final Map<String, int> distribution;
  final int totalPoints;

  const PuzzleStats({
    this.played = 0,
    this.won = 0,
    this.winRate = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.distribution = const {},
    this.totalPoints = 0,
  });

  factory PuzzleStats.fromJson(Map<String, dynamic> j) {
    final dist = <String, int>{};
    final raw = j['distribution'];
    if (raw is Map) {
      raw.forEach((k, v) => dist['$k'] = (v as num?)?.toInt() ?? 0);
    }
    return PuzzleStats(
      played: (j['played'] as num?)?.toInt() ?? 0,
      won: (j['won'] as num?)?.toInt() ?? 0,
      winRate: (j['win_rate'] as num?)?.toInt() ?? 0,
      currentStreak: (j['current_streak'] as num?)?.toInt() ?? 0,
      bestStreak: (j['best_streak'] as num?)?.toInt() ?? 0,
      distribution: dist,
      totalPoints: (j['total_points'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Puzzle ka koi bhi error. UI sirf `message` dikhata hai.
class PuzzleException implements Exception {
  final String message;
  final int? statusCode;
  const PuzzleException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}
