/// Home screen ke saare data models.
/// Har model mein fromJson hai taake backend ka JSON seedha lag jaye.
/// Field names backend se match na karein to sirf fromJson badlo.

class HomeStats {
  final int points;
  final int streak;
  final double progress; // 0.0 - 1.0

  const HomeStats({
    required this.points,
    required this.streak,
    required this.progress,
  });

  factory HomeStats.fromJson(Map<String, dynamic> j) => HomeStats(
        points: (j['points'] as num).toInt(),
        streak: (j['streak'] as num).toInt(),
        progress: (j['progress'] as num).toDouble(),
      );
}

/// "Continue learning" card ka course.
class ContinueCourse {
  final String id;
  final String title;
  final String chapter; // e.g. "Chapter 04 • Lift & Drag"
  final double progress; // 0.0 - 1.0
  final String iconKey;

  const ContinueCourse({
    required this.id,
    required this.title,
    required this.chapter,
    required this.progress,
    this.iconKey = 'wing',
  });

  factory ContinueCourse.fromJson(Map<String, dynamic> j) => ContinueCourse(
        id: j['id'].toString(),
        title: j['title'] as String,
        chapter: j['chapter'] as String,
        progress: (j['progress'] as num).toDouble(),
        iconKey: (j['icon'] as String?) ?? 'wing',
      );
}

/// "Your learning plan" ki ek row. type: 'notes' | 'quiz' | 'practice'
class PlanItem {
  final String id;
  final String type;
  final String title;
  final String subtitle;

  /// Kis course / lesson se juda hai (tap par wahin khulta hai). Null ho sakta hai.
  final String? courseId;
  final String? courseTitle;
  final String? lessonId;

  const PlanItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.courseId,
    this.courseTitle,
    this.lessonId,
  });

  factory PlanItem.fromJson(Map<String, dynamic> j) => PlanItem(
        id: j['id'].toString(),
        type: j['type'] as String,
        title: j['title'] as String,
        subtitle: j['subtitle'] as String,
      );
}

/// Study planner ka ek task (aaj ka).
class StudyTask {
  final String id;
  final String title;
  final String subject;
  final int durationMin;
  final bool done;

  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.durationMin,
    this.done = false,
  });

  StudyTask copyWith({bool? done}) => StudyTask(
        id: id,
        title: title,
        subject: subject,
        durationMin: durationMin,
        done: done ?? this.done,
      );

  factory StudyTask.fromJson(Map<String, dynamic> j) => StudyTask(
        id: j['id'].toString(),
        title: j['title'] as String,
        subject: j['subject'] as String,
        durationMin: (j['duration_min'] as num).toInt(),
        done: (j['done'] as bool?) ?? false,
      );
}

/// Add-task form se aane wala data (id backend/mock khud banata hai).
class NewTaskInput {
  final String title;
  final String subject;
  final int durationMin;

  /// Courses se aane wale tasks ke liye (optional). Backend inko task ke
  /// sath save kare to baad mein "course kholo" ka link ban sakta hai.
  final String? courseId;
  final String? lessonId;

  const NewTaskInput({
    required this.title,
    required this.subject,
    required this.durationMin,
    this.courseId,
    this.lessonId,
  });

  /// POST body. Keys backend se match na karein to sirf yahan badlo.
  Map<String, dynamic> toJson(DateTime date) => {
        'title': title,
        'subject': subject,
        'duration_min': durationMin,
        'date': date.toIso8601String().substring(0, 10),
        if (courseId != null) 'course_id': courseId,
        if (lessonId != null) 'lesson_id': lessonId,
      };
}

/// "Recommended for you" ka course.
class RecommendedCourse {
  final String id;
  final String title;
  final String level;
  final double rating;
  final double? progress; // null => abhi start nahi kiya
  final String iconKey;

  const RecommendedCourse({
    required this.id,
    required this.title,
    required this.level,
    required this.rating,
    this.progress,
    this.iconKey = 'wing',
  });

  factory RecommendedCourse.fromJson(Map<String, dynamic> j) =>
      RecommendedCourse(
        id: j['id'].toString(),
        title: j['title'] as String,
        level: j['level'] as String,
        rating: (j['rating'] as num).toDouble(),
        progress: (j['progress'] as num?)?.toDouble(),
        iconKey: (j['icon'] as String?) ?? 'wing',
      );
}

/// Poori Home screen ka data ek jagah.
class HomeData {
  final HomeStats stats;
  final ContinueCourse? continueCourse; // null => koi course start nahi
  final List<PlanItem> plan;
  final List<StudyTask> tasks;
  final List<RecommendedCourse> recommended;

  const HomeData({
    required this.stats,
    required this.continueCourse,
    required this.plan,
    required this.tasks,
    required this.recommended,
  });
}

/// Home ka koi bhi error (network, server...). UI sirf `message` dikhata hai.
class HomeException implements Exception {
  final String message;
  const HomeException(this.message);

  @override
  String toString() => message;
}
