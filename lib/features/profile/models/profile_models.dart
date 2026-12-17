import '../../home/widgets/stat_sheets.dart' show kPointsPerLevel;

/// Profile / Settings ke saare data models.
/// Har model mein fromJson hai taake backend ka JSON seedha lag jaye.
/// Field names backend se match na karein to sirf fromJson / toJson badlo.

/// Points se level. Rule Home ki stat sheet jaisa hi hai:
/// level = points ~/ kPointsPerLevel + 1 (kPointsPerLevel stat_sheets.dart mein).
class LevelInfo {
  final int level;
  final String title;
  final int pointsIntoLevel;
  final int pointsToNext;
  final double progress; // 0.0 - 1.0

  const LevelInfo({
    required this.level,
    required this.title,
    required this.pointsIntoLevel,
    required this.pointsToNext,
    required this.progress,
  });

  static const List<String> _titles = [
    'Beginner',
    'Explorer',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  /// Level ke naam (profile ki level journey inhein dikhati hai).
  static List<String> get titles => _titles;

  factory LevelInfo.fromPoints(int points) {
    final p = points < 0 ? 0 : points;
    final level = p ~/ kPointsPerLevel + 1;
    final into = p % kPointsPerLevel;
    final idx = (level - 1).clamp(0, _titles.length - 1).toInt();
    return LevelInfo(
      level: level,
      title: _titles[idx],
      pointsIntoLevel: into,
      pointsToNext: kPointsPerLevel - into,
      progress: into / kPointsPerLevel,
    );
  }
}

class UserProfile {
  final String id;
  final String name;
  final String email;

  /// Avatar ka key ('initial', 'plane', 'rocket'...). Presets profile_avatar.dart mein.
  final String avatarKey;
  final String university;
  final String degree;
  final String semester;
  final String learningPreference;
  final String about;

  // Stats (read-only, backend hisaab lagata hai)
  final int points;
  final int streak;
  final int coursesCompleted;
  final int certificates;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarKey = 'initial',
    this.university = '',
    this.degree = '',
    this.semester = '',
    this.learningPreference = '',
    this.about = '',
    this.points = 0,
    this.streak = 0,
    this.coursesCompleted = 0,
    this.certificates = 0,
  });

  LevelInfo get levelInfo => LevelInfo.fromPoints(points);

  UserProfile copyWith({
    String? name,
    String? avatarKey,
    String? university,
    String? degree,
    String? semester,
    String? learningPreference,
    String? about,
  }) =>
      UserProfile(
        id: id,
        name: name ?? this.name,
        email: email,
        avatarKey: avatarKey ?? this.avatarKey,
        university: university ?? this.university,
        degree: degree ?? this.degree,
        semester: semester ?? this.semester,
        learningPreference: learningPreference ?? this.learningPreference,
        about: about ?? this.about,
        points: points,
        streak: streak,
        coursesCompleted: coursesCompleted,
        certificates: certificates,
      );

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j['id'].toString(),
        name: j['name'] as String,
        email: j['email'] as String,
        avatarKey: (j['avatar'] as String?) ?? 'initial',
        university: (j['university'] as String?) ?? '',
        degree: (j['degree'] as String?) ?? '',
        semester: (j['semester'] as String?) ?? '',
        learningPreference: (j['learning_preference'] as String?) ?? '',
        about: (j['about'] as String?) ?? '',
        points: (j['points'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        coursesCompleted: (j['courses_completed'] as num?)?.toInt() ?? 0,
        certificates: (j['certificates'] as num?)?.toInt() ?? 0,
      );
}

/// Edit Profile form se aane wala data (email / stats badalte nahi).
class UpdateProfileInput {
  final String name;
  final String university;
  final String degree;
  final String semester;
  final String learningPreference;
  final String about;

  const UpdateProfileInput({
    required this.name,
    required this.university,
    required this.degree,
    required this.semester,
    required this.learningPreference,
    required this.about,
  });

  /// PUT body. Keys backend se match na karein to sirf yahan badlo.
  Map<String, dynamic> toJson() => {
        'name': name,
        'university': university,
        'degree': degree,
        'semester': semester,
        'learning_preference': learningPreference,
        'about': about,
      };
}

/// Settings screen ke switches + theme.
class AppSettings {
  final bool studyReminders;
  final bool achievementAlerts;
  final bool courseUpdates;
  final bool quizReminders;
  final String theme; // 'light' | 'dark' | 'system'

  const AppSettings({
    this.studyReminders = true,
    this.achievementAlerts = true,
    this.courseUpdates = true,
    this.quizReminders = true,
    this.theme = 'light',
  });

  AppSettings copyWith({
    bool? studyReminders,
    bool? achievementAlerts,
    bool? courseUpdates,
    bool? quizReminders,
    String? theme,
  }) =>
      AppSettings(
        studyReminders: studyReminders ?? this.studyReminders,
        achievementAlerts: achievementAlerts ?? this.achievementAlerts,
        courseUpdates: courseUpdates ?? this.courseUpdates,
        quizReminders: quizReminders ?? this.quizReminders,
        theme: theme ?? this.theme,
      );

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        studyReminders: (j['study_reminders'] as bool?) ?? true,
        achievementAlerts: (j['achievement_alerts'] as bool?) ?? true,
        courseUpdates: (j['course_updates'] as bool?) ?? true,
        quizReminders: (j['quiz_reminders'] as bool?) ?? true,
        theme: (j['theme'] as String?) ?? 'light',
      );

  Map<String, dynamic> toJson() => {
        'study_reminders': studyReminders,
        'achievement_alerts': achievementAlerts,
        'course_updates': courseUpdates,
        'quiz_reminders': quizReminders,
        'theme': theme,
      };
}

/// Aik din ki activity (us din kitne points kamaye). Week strip ke liye.
class DayActivity {
  final DateTime day;
  final int points;
  const DayActivity({required this.day, required this.points});

  bool get active => points > 0;

  factory DayActivity.fromJson(Map<String, dynamic> j) {
    final d = DateTime.tryParse('${j['day']}') ?? DateTime.now();
    return DayActivity(
      day: DateTime(d.year, d.month, d.day),
      points: (j['points'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Profile ka koi bhi error (network, server, galat password...).
/// UI sirf `message` dikhata hai.
class ProfileException implements Exception {
  final String message;
  const ProfileException(this.message);

  @override
  String toString() => message;
}
