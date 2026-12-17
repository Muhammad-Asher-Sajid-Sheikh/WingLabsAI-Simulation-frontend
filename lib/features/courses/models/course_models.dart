/// Courses ke saare data models.
/// Har model mein fromJson hai taake backend ka JSON seedha lag jaye.
/// Field names backend se match na karein to sirf fromJson badlo.

class CourseLesson {
  final String id;
  final String title;
  final int durationMin;

  /// 'video' | 'notes' | 'quiz' | 'code'
  final String type;
  final bool done;

  const CourseLesson({
    required this.id,
    required this.title,
    required this.durationMin,
    required this.type,
    this.done = false,
  });

  CourseLesson copyWith({bool? done}) => CourseLesson(
        id: id,
        title: title,
        durationMin: durationMin,
        type: type,
        done: done ?? this.done,
      );

  factory CourseLesson.fromJson(Map<String, dynamic> j) => CourseLesson(
        id: j['id'].toString(),
        title: j['title'] as String,
        durationMin: ((j['duration_min'] as num?) ?? 10).toInt(),
        type: (j['type'] as String?) ?? 'video',
        done: (j['done'] as bool?) ?? false,
      );
}

class CourseChapter {
  final String id;
  final String title;
  final List<CourseLesson> lessons;

  const CourseChapter({
    required this.id,
    required this.title,
    required this.lessons,
  });

  int get durationMin => lessons.fold<int>(0, (a, l) => a + l.durationMin);
  int get doneCount => lessons.where((l) => l.done).length;

  factory CourseChapter.fromJson(Map<String, dynamic> j) => CourseChapter(
        id: j['id'].toString(),
        title: j['title'] as String,
        lessons: ((j['lessons'] as List?) ?? [])
            .map((e) => CourseLesson.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Course {
  final String id;
  final String title;
  final String description;
  final String category;

  /// 'Beginner' | 'Intermediate' | 'Advanced'
  final String level;
  final double rating;
  final int ratingCount;
  final int durationMin;
  final int lessonCount;

  /// Icon ka naam (home_common.dart ka iconForKey). Backend ke paas image ho
  /// to baad mein thumbnail field add kar sakte hain.
  final String iconKey;
  final String instructorName;
  final String instructorTitle;
  final List<String> whatYouLearn;

  final bool isEnrolled;
  final bool isBookmarked;

  /// 0.0 - 1.0 (enroll na ho to 0)
  final double progress;

  /// Jaise "Chapter 04 • Lift & Drag" (enrolled courses ke liye)
  final String? currentChapter;

  /// Sirf detail endpoint mein aate hain. List mein khali.
  final List<CourseChapter> chapters;

  const Course({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.rating,
    required this.ratingCount,
    required this.durationMin,
    required this.lessonCount,
    this.iconKey = 'wing',
    this.instructorName = '',
    this.instructorTitle = '',
    this.whatYouLearn = const [],
    this.isEnrolled = false,
    this.isBookmarked = false,
    this.progress = 0,
    this.currentChapter,
    this.chapters = const [],
  });

  bool get started => isEnrolled && progress > 0;
  bool get completed => isEnrolled && progress >= 1;

  String get durationLabel {
    final h = durationMin ~/ 60;
    final m = durationMin % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  /// Barah-e-raast sab lessons ek list mein.
  List<CourseLesson> get allLessons =>
      [for (final c in chapters) ...c.lessons];

  Course copyWith({
    bool? isEnrolled,
    bool? isBookmarked,
    double? progress,
    List<CourseChapter>? chapters,
  }) =>
      Course(
        id: id,
        title: title,
        description: description,
        category: category,
        level: level,
        rating: rating,
        ratingCount: ratingCount,
        durationMin: durationMin,
        lessonCount: lessonCount,
        iconKey: iconKey,
        instructorName: instructorName,
        instructorTitle: instructorTitle,
        whatYouLearn: whatYouLearn,
        isEnrolled: isEnrolled ?? this.isEnrolled,
        isBookmarked: isBookmarked ?? this.isBookmarked,
        progress: progress ?? this.progress,
        currentChapter: currentChapter,
        chapters: chapters ?? this.chapters,
      );

  /// Lesson tick karne par UI foran badalne ke liye (backend ke jawab se pehle).
  Course withLessonDone(String lessonId, bool done) {
    final newChapters = chapters
        .map((c) => CourseChapter(
              id: c.id,
              title: c.title,
              lessons: c.lessons
                  .map((l) => l.id == lessonId ? l.copyWith(done: done) : l)
                  .toList(),
            ))
        .toList();
    final total = newChapters.fold<int>(0, (a, c) => a + c.lessons.length);
    final doneN = newChapters.fold<int>(0, (a, c) => a + c.doneCount);
    return copyWith(
      chapters: newChapters,
      progress: total == 0 ? 0.0 : doneN / total,
    );
  }

  factory Course.fromJson(Map<String, dynamic> j) {
    final ins = (j['instructor'] as Map?)?.cast<String, dynamic>();
    return Course(
      id: j['id'].toString(),
      title: j['title'] as String,
      description: (j['description'] as String?) ?? '',
      category: (j['category'] as String?) ?? 'General',
      level: (j['level'] as String?) ?? 'Beginner',
      rating: ((j['rating'] as num?) ?? 0).toDouble(),
      ratingCount: ((j['rating_count'] as num?) ?? 0).toInt(),
      durationMin: ((j['duration_min'] as num?) ?? 0).toInt(),
      lessonCount: ((j['lesson_count'] as num?) ?? 0).toInt(),
      iconKey: (j['icon'] as String?) ?? 'wing',
      instructorName: (ins?['name'] as String?) ?? '',
      instructorTitle: (ins?['title'] as String?) ?? '',
      whatYouLearn:
          ((j['what_you_learn'] as List?) ?? []).map((e) => '$e').toList(),
      isEnrolled: (j['is_enrolled'] as bool?) ?? false,
      isBookmarked: (j['is_bookmarked'] as bool?) ?? false,
      progress: ((j['progress'] as num?) ?? 0).toDouble(),
      currentChapter: j['current_chapter'] as String?,
      chapters: ((j['chapters'] as List?) ?? [])
          .map((e) => CourseChapter.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ----------------------- achievements -----------------------

class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String iconKey;
  final bool unlocked;

  /// 0.0 - 1.0 (locked badge ki progress)
  final double progress;

  /// 0 = bronze, 1 = silver, 2 = gold
  final int tier;

  const AchievementBadge({
    this.tier = 0,
    required this.id,
    required this.title,
    required this.description,
    required this.iconKey,
    required this.unlocked,
    required this.progress,
  });

  factory AchievementBadge.fromJson(Map<String, dynamic> j) =>
      AchievementBadge(
        id: j['id'].toString(),
        tier: ((j['tier'] as num?) ?? 0).toInt(),
        title: j['title'] as String,
        description: (j['description'] as String?) ?? '',
        iconKey: (j['icon'] as String?) ?? 'trophy',
        unlocked: (j['unlocked'] as bool?) ?? false,
        progress: ((j['progress'] as num?) ?? 0).toDouble(),
      );
}

class AchievementsData {
  final int points;
  final int level;
  final String levelName;
  final int currentLevelPoints;
  final int nextLevelPoints;
  final int streak;
  final int longestStreak;

  /// Mon..Sun ke study minutes (7 values)
  final List<int> weeklyMinutes;
  final List<AchievementBadge> badges;

  const AchievementsData({
    required this.points,
    required this.level,
    required this.levelName,
    required this.currentLevelPoints,
    required this.nextLevelPoints,
    required this.streak,
    required this.longestStreak,
    required this.weeklyMinutes,
    required this.badges,
  });

  double get levelProgress {
    final span = nextLevelPoints - currentLevelPoints;
    if (span <= 0) return 1;
    return ((points - currentLevelPoints) / span).clamp(0.0, 1.0).toDouble();
  }

  factory AchievementsData.fromJson(Map<String, dynamic> j) =>
      AchievementsData(
        points: (j['points'] as num).toInt(),
        level: (j['level'] as num).toInt(),
        levelName: j['level_name'] as String,
        currentLevelPoints: (j['current_level_points'] as num).toInt(),
        nextLevelPoints: (j['next_level_points'] as num).toInt(),
        streak: (j['streak'] as num).toInt(),
        longestStreak: ((j['longest_streak'] as num?) ?? 0).toInt(),
        weeklyMinutes: ((j['weekly_minutes'] as List?) ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
        badges: ((j['badges'] as List?) ?? [])
            .map((e) => AchievementBadge.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Courses ka koi bhi error (network, server...). UI sirf `message` dikhata hai.
class CoursesException implements Exception {
  final String message;
  const CoursesException(this.message);

  @override
  String toString() => message;
}
