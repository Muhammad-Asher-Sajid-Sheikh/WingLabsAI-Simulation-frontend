import '../models/course_models.dart';
import 'courses_repository.dart';

/// Temporary fake backend (dummy data) taake Courses poora test ho sake.
/// Backend ready hone par is file ki jagah ApiCoursesRepository lagao.
///
/// Saara dummy data (aerodynamics / aerospace courses, badges) sirf is ek
/// file mein hai - UI mein kahin nahi.
class MockCoursesRepository implements CoursesRepository {
  static const _readDelay = Duration(milliseconds: 600);
  static const _writeDelay = Duration(milliseconds: 250);

  // ---------- state (memory mein) ----------
  final Set<String> _enrolled = {'c-aero-101', 'c-flight-mech'};
  final Set<String> _saved = {'c-supersonic'};
  final Map<String, Set<String>> _done = {};

  static const Map<String, double> _seedProgress = {
    'c-aero-101': 0.68,
    'c-flight-mech': 0.35,
  };
  late final int _seedLessons = _countSeed();

  MockCoursesRepository() {
    for (final d in _defs) {
      final ids = d.lessonIds;
      final n = (ids.length * (_seedProgress[d.id] ?? 0)).round();
      _done[d.id] = ids.take(n).toSet();
    }
  }

  int _countSeed() {
    int n = 0;
    for (final d in _defs) {
      n += (d.lessonIds.length * (_seedProgress[d.id] ?? 0)).round();
    }
    return n;
  }

  _Def _def(String id) {
    for (final d in _defs) {
      if (d.id == id) return d;
    }
    throw const CoursesException('Course not found.');
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  Course _build(_Def d, {required bool full}) {
    final done = _done[d.id] ?? <String>{};
    final chapters = d.chapters
        .map((c) => CourseChapter(
              id: c.id,
              title: c.title,
              lessons: c.lessons
                  .map((l) => l.copyWith(done: done.contains(l.id)))
                  .toList(),
            ))
        .toList();
    final total = d.lessonIds.length;
    final enrolled = _enrolled.contains(d.id);

    String? current;
    if (enrolled) {
      for (int i = 0; i < chapters.length; i++) {
        if (chapters[i].doneCount < chapters[i].lessons.length) {
          current = 'Chapter ${_two(i + 1)} • ${chapters[i].title}';
          break;
        }
      }
      current ??= 'Completed';
    }

    return Course(
      id: d.id,
      title: d.title,
      description: d.description,
      category: d.category,
      level: d.level,
      rating: d.rating,
      ratingCount: d.ratingCount,
      durationMin: chapters.fold<int>(0, (a, c) => a + c.durationMin),
      lessonCount: total,
      iconKey: d.iconKey,
      instructorName: d.instructor,
      instructorTitle: d.instructorTitle,
      whatYouLearn: d.learn,
      isEnrolled: enrolled,
      isBookmarked: _saved.contains(d.id),
      progress: total == 0 ? 0.0 : done.length / total,
      currentChapter: current,
      chapters: full ? chapters : const [],
    );
  }

  // ---------- CoursesRepository ----------
  @override
  Future<List<Course>> getCourses() async {
    await Future.delayed(_readDelay);
    return _defs.map((d) => _build(d, full: false)).toList();
  }

  @override
  Future<Course> getCourseDetail(String id) async {
    await Future.delayed(_readDelay);
    return _build(_def(id), full: true);
  }

  @override
  Future<Course> enroll(String id) async {
    await Future.delayed(_writeDelay);
    final d = _def(id);
    _enrolled.add(id);
    _done.putIfAbsent(id, () => <String>{});
    return _build(d, full: true);
  }

  @override
  Future<Course> setBookmark(String id, bool bookmarked) async {
    await Future.delayed(_writeDelay);
    final d = _def(id);
    if (bookmarked) {
      _saved.add(id);
    } else {
      _saved.remove(id);
    }
    return _build(d, full: true);
  }

  @override
  Future<Course> setLessonDone(
      String courseId, String lessonId, bool done) async {
    await Future.delayed(_writeDelay);
    final d = _def(courseId);
    if (!_enrolled.contains(courseId)) {
      throw const CoursesException('Enroll in this course first.');
    }
    final set = _done.putIfAbsent(courseId, () => <String>{});
    if (done) {
      set.add(lessonId);
    } else {
      set.remove(lessonId);
    }
    return _build(d, full: true);
  }

  @override
  Future<AchievementsData> getAchievements() async {
    await Future.delayed(_readDelay);
    int lessons = 0;
    for (final s in _done.values) {
      lessons += s.length;
    }
    final points = 1240 + (lessons - _seedLessons) * 10;

    const names = ['Cadet', 'Pilot', 'Navigator', 'Captain', 'Ace'];
    const th = [0, 500, 1000, 2000, 4000, 8000];
    int lvl = 0;
    for (int i = 0; i < names.length; i++) {
      if (points >= th[i]) lvl = i;
    }
    final aero = _build(_def('c-aero-101'), full: false);

    return AchievementsData(
      points: points,
      level: lvl + 1,
      levelName: names[lvl],
      currentLevelPoints: th[lvl],
      nextLevelPoints: th[lvl + 1],
      streak: 7,
      longestStreak: 12,
      weeklyMinutes: const [35, 50, 20, 65, 40, 0, 25],
      badges: [
        const AchievementBadge(
            id: 'b1',
            title: 'First Flight',
            description: 'Complete your first lesson',
            iconKey: 'wing',
            unlocked: true,
            progress: 1),
        const AchievementBadge(
            id: 'b2',
            title: '7-Day Streak',
            description: 'Study 7 days in a row',
            iconKey: 'fire',
            unlocked: true,
            progress: 1),
        AchievementBadge(
            id: 'b3',
            title: 'Aero Explorer',
            description: 'Finish Introduction to Aerodynamics',
            iconKey: 'air',
            unlocked: aero.progress >= 1,
            progress: aero.progress),
        const AchievementBadge(
            id: 'b4',
            title: 'Quiz Master',
            description: 'Score 90%+ in 5 quizzes',
            iconKey: 'quiz',
            unlocked: false,
            progress: 0.6),
        const AchievementBadge(
            id: 'b5',
            title: 'Code Pilot',
            description: 'Finish 10 code practice lessons',
            iconKey: 'code',
            unlocked: false,
            progress: 0.3),
        const AchievementBadge(
            id: 'b6',
            title: 'Planner Pro',
            description: 'Complete 20 study tasks',
            iconKey: 'calendar',
            unlocked: false,
            progress: 0.45),
        const AchievementBadge(
            id: 'b7',
            title: '30-Day Streak',
            description: 'Study 30 days in a row',
            iconKey: 'fire',
            unlocked: false,
            progress: 0.23),
        const AchievementBadge(
            id: 'b8',
            title: 'Rocket Scientist',
            description: 'Finish 3 advanced courses',
            iconKey: 'rocket',
            unlocked: false,
            progress: 0),
      ],
    );
  }
}

// ======================= dummy catalogue =======================

class _Def {
  final String id;
  final String title;
  final String description;
  final String category;
  final String level;
  final double rating;
  final int ratingCount;
  final String iconKey;
  final String instructor;
  final String instructorTitle;
  final List<String> learn;
  final List<CourseChapter> chapters;

  const _Def({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.rating,
    required this.ratingCount,
    required this.iconKey,
    required this.instructor,
    required this.instructorTitle,
    required this.learn,
    required this.chapters,
  });

  List<String> get lessonIds =>
      [for (final c in chapters) for (final l in c.lessons) l.id];
}

/// Chapter banane ka chhota helper. Aakhri lesson quiz hota hai, doosra notes,
/// 'Mini code' wale lessons code practice.
CourseChapter _ch(String id, String title, List<String> lessons) {
  return CourseChapter(
    id: id,
    title: title,
    lessons: [
      for (int i = 0; i < lessons.length; i++)
        CourseLesson(
          id: '$id-l${i + 1}',
          title: lessons[i],
          durationMin: 8 + (i % 3) * 4,
          type: lessons[i].startsWith('Mini code')
              ? 'code'
              : (i == lessons.length - 1
                  ? 'quiz'
                  : (i == 1 ? 'notes' : 'video')),
        ),
    ],
  );
}

final List<_Def> _defs = [
  _Def(
    id: 'c-aero-101',
    title: 'Introduction to Aerodynamics',
    description:
        'Understand lift, drag and airflow, the science that keeps every aircraft in the air.',
    category: 'Aerodynamics',
    level: 'Beginner',
    rating: 4.8,
    ratingCount: 12400,
    iconKey: 'wing',
    instructor: 'Dr. Ayesha Malik',
    instructorTitle: 'Aerospace Engineer, 12 years experience',
    learn: [
      'Forces of flight: lift, drag, thrust, weight',
      "Pressure, velocity and Bernoulli's principle",
      'Boundary layer and flow separation',
    ],
    chapters: [
      _ch('aero1', 'Basics of Flight', [
        'What is aerodynamics?',
        'The four forces of flight',
        'Atmosphere and ISA',
        'Airflow and streamlines',
        'Quiz: Basics'
      ]),
      _ch('aero2', 'Fluid Mechanics Essentials', [
        'Pressure and density',
        'Continuity equation',
        "Bernoulli's principle",
        'Viscosity and Reynolds number',
        'Quiz: Fluid basics'
      ]),
      _ch('aero3', 'Airfoils and Lift', [
        'Airfoil geometry',
        'Angle of attack',
        'Lift coefficient',
        'Stall behaviour',
        'Quiz: Airfoils'
      ]),
      _ch('aero4', 'Lift & Drag', [
        'Parasite drag',
        'Induced drag',
        'Boundary layer',
        'Flow separation',
        'Quiz: Drag'
      ]),
      _ch('aero5', 'Wind Tunnel Practice', [
        'Wind tunnel basics',
        'Measuring forces',
        'Reading test data',
        'Mini project: Airfoil test',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-principles',
    title: 'Principles of Flight',
    description:
        'How aircraft fly, from controls and manoeuvres to the basics of performance.',
    category: 'Flight Dynamics',
    level: 'Beginner',
    rating: 4.7,
    ratingCount: 9800,
    iconKey: 'wing',
    instructor: 'Capt. Hamza Raza',
    instructorTitle: 'Airline Pilot and Instructor',
    learn: [
      'Aircraft parts and control surfaces',
      'Take-off, climb, cruise and landing',
      'Basic aircraft performance',
    ],
    chapters: [
      _ch('pf1', 'Aircraft Anatomy', [
        'Fuselage, wings and tail',
        'Control surfaces',
        'Flight instruments',
        'Quiz: Anatomy'
      ]),
      _ch('pf2', 'Controlling the Aircraft', [
        'Pitch, roll and yaw',
        'Trim and stability',
        'Turning flight',
        'Quiz: Controls'
      ]),
      _ch('pf3', 'Phases of Flight', [
        'Take-off',
        'Climb and cruise',
        'Descent and landing',
        'Quiz: Phases'
      ]),
    ],
  ),
  _Def(
    id: 'c-airfoil',
    title: 'Airfoil Design Basics',
    description:
        'Airfoil shapes, NACA series, finite wings and high-lift devices explained simply.',
    category: 'Aerodynamics',
    level: 'Beginner',
    rating: 4.6,
    ratingCount: 6100,
    iconKey: 'air',
    instructor: 'Dr. Usman Tariq',
    instructorTitle: 'Professor of Aerodynamics',
    learn: [
      'Thin airfoil theory and NACA series',
      'Finite wings and induced drag',
      'Flaps, slats and high-lift design',
    ],
    chapters: [
      _ch('af1', 'Airfoil Theory', [
        'Thin airfoil theory',
        'Camber and thickness',
        'NACA airfoil series',
        'Quiz: Airfoil theory'
      ]),
      _ch('af2', 'Finite Wings', [
        'Wing planform',
        'Lifting line theory',
        'Induced drag and aspect ratio',
        'Quiz: Finite wings'
      ]),
      _ch('af3', 'High-Lift Devices', [
        'Flaps',
        'Slats and slots',
        'Stall control',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-flight-mech',
    title: 'Flight Mechanics',
    description:
        'Static and dynamic stability, control and the equations of aircraft motion.',
    category: 'Flight Dynamics',
    level: 'Intermediate',
    rating: 4.8,
    ratingCount: 5200,
    iconKey: 'compass',
    instructor: 'Dr. Kamran Ali',
    instructorTitle: 'Flight Dynamics Specialist',
    learn: [
      'Static and dynamic stability',
      'Longitudinal and lateral modes',
      'Control power and trim',
    ],
    chapters: [
      _ch('fm1', 'Stability Concepts', [
        'Static stability',
        'Dynamic stability',
        'Neutral point',
        'Quiz: Concepts'
      ]),
      _ch('fm2', 'Longitudinal Motion', [
        'Pitching moment',
        'Phugoid mode',
        'Short period mode',
        'Quiz: Longitudinal'
      ]),
      _ch('fm3', 'Lateral-Directional Motion', [
        'Dutch roll',
        'Spiral mode',
        'Roll subsidence',
        'Quiz: Lateral'
      ]),
      _ch('fm4', 'Control', [
        'Elevator sizing',
        'Trim analysis',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-propulsion',
    title: 'Aircraft Propulsion',
    description:
        'Turbojet, turbofan and turboprop engines, from the Brayton cycle to real hardware.',
    category: 'Propulsion',
    level: 'Intermediate',
    rating: 4.7,
    ratingCount: 7400,
    iconKey: 'engine',
    instructor: 'Eng. Sana Iqbal',
    instructorTitle: 'Propulsion Engineer',
    learn: [
      'How jet engines produce thrust',
      'Brayton cycle and engine efficiency',
      'Compressors, combustors and turbines',
    ],
    chapters: [
      _ch('pr1', 'Engine Types', [
        'Turbojet',
        'Turbofan',
        'Turboprop and turboshaft',
        'Quiz: Engine types'
      ]),
      _ch('pr2', 'Thermodynamic Cycle', [
        'Brayton cycle',
        'Thrust equation',
        'Efficiency metrics',
        'Quiz: Cycle'
      ]),
      _ch('pr3', 'Core Components', [
        'Inlets and diffusers',
        'Compressors',
        'Combustors',
        'Turbines and nozzles',
        'Quiz: Components'
      ]),
    ],
  ),
  _Def(
    id: 'c-supersonic',
    title: 'Supersonic Flow & Shock Waves',
    description:
        'Mach number, shock waves, nozzles and supersonic flight explained step by step.',
    category: 'Aerodynamics',
    level: 'Advanced',
    rating: 4.9,
    ratingCount: 3200,
    iconKey: 'speed',
    instructor: 'Dr. Imran Qureshi',
    instructorTitle: 'High-speed Aerodynamics Researcher',
    learn: [
      'Speed of sound and Mach number',
      'Normal and oblique shock waves',
      'Nozzle flow and supersonic airfoils',
    ],
    chapters: [
      _ch('ss1', 'Compressibility Basics', [
        'Speed of sound',
        'Mach number regimes',
        'Isentropic flow',
        'Quiz: Basics'
      ]),
      _ch('ss2', 'Shock Waves', [
        'Normal shocks',
        'Oblique shocks',
        'Expansion fans',
        'Quiz: Shocks'
      ]),
      _ch('ss3', 'Nozzles and Wings', [
        'Converging-diverging nozzle',
        'Wave drag',
        'Swept wings and area rule',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-rocket',
    title: 'Rocket Propulsion & Orbital Mechanics',
    description:
        'Rocket equation, staging, orbits and how spacecraft reach space.',
    category: 'Propulsion',
    level: 'Advanced',
    rating: 4.7,
    ratingCount: 4500,
    iconKey: 'rocket',
    instructor: 'Dr. Farah Siddiqui',
    instructorTitle: 'Space Systems Engineer',
    learn: [
      'Tsiolkovsky rocket equation',
      'Liquid and solid propellants',
      'Orbits, transfers and re-entry',
    ],
    chapters: [
      _ch('rk1', 'Rocket Fundamentals', [
        'Rocket thrust',
        'Tsiolkovsky equation',
        'Staging',
        'Quiz: Fundamentals'
      ]),
      _ch('rk2', 'Orbital Mechanics', [
        "Kepler's laws",
        'Orbit types',
        'Hohmann transfer',
        'Quiz: Orbits'
      ]),
      _ch('rk3', 'Launch and Re-entry', [
        'Ascent trajectory',
        'Re-entry heating',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-structures',
    title: 'Aircraft Structures & Materials',
    description:
        'Loads, stresses and the materials that keep airframes light and strong.',
    category: 'Structures',
    level: 'Intermediate',
    rating: 4.5,
    ratingCount: 3900,
    iconKey: 'structures',
    instructor: 'Eng. Bilal Ahmed',
    instructorTitle: 'Structures Engineer',
    learn: [
      'Aircraft loads and the V-n diagram',
      'Aluminium, titanium and composites',
      'Fatigue and damage tolerance',
    ],
    chapters: [
      _ch('sr1', 'Loads', [
        'Flight loads',
        'V-n diagram',
        'Load paths',
        'Quiz: Loads'
      ]),
      _ch('sr2', 'Materials', [
        'Aluminium alloys',
        'Titanium and steel',
        'Composites',
        'Quiz: Materials'
      ]),
      _ch('sr3', 'Fatigue', [
        'Fatigue basics',
        'Crack growth',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-avionics',
    title: 'Avionics & Flight Control Systems',
    description:
        'Cockpit instruments, autopilot, navigation and fly-by-wire systems.',
    category: 'Aircraft Systems',
    level: 'Intermediate',
    rating: 4.6,
    ratingCount: 4300,
    iconKey: 'avionics',
    instructor: 'Eng. Zainab Shah',
    instructorTitle: 'Avionics Engineer',
    learn: [
      'Primary flight instruments',
      'Autopilot and control loops',
      'GPS, INS and fly-by-wire',
    ],
    chapters: [
      _ch('av1', 'Flight Instruments', [
        'Pitot-static system',
        'Gyroscopic instruments',
        'Glass cockpit',
        'Quiz: Instruments'
      ]),
      _ch('av2', 'Navigation', [
        'GPS',
        'Inertial navigation',
        'VOR and ILS',
        'Quiz: Navigation'
      ]),
      _ch('av3', 'Flight Control', [
        'PID control',
        'Autopilot modes',
        'Fly-by-wire',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-uav',
    title: 'Drone & UAV Fundamentals',
    description:
        'Multirotors and fixed-wing drones, from design basics to safe flying.',
    category: 'Aircraft Systems',
    level: 'Beginner',
    rating: 4.8,
    ratingCount: 8600,
    iconKey: 'drone',
    instructor: 'Eng. Daniyal Khan',
    instructorTitle: 'UAV Designer',
    learn: [
      'Multirotor and fixed-wing basics',
      'Motors, propellers and batteries',
      'Flight controllers and safe flying',
    ],
    chapters: [
      _ch('uv1', 'Drone Basics', [
        'Types of UAVs',
        'How multirotors fly',
        'Fixed-wing drones',
        'Quiz: Basics'
      ]),
      _ch('uv2', 'Components', [
        'Motors and ESCs',
        'Propeller selection',
        'Batteries',
        'Quiz: Components'
      ]),
      _ch('uv3', 'Flight and Safety', [
        'Flight controllers',
        'Pre-flight checks',
        'Rules and safety',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-rotor',
    title: 'Helicopter & Rotorcraft Aerodynamics',
    description:
        'Rotor theory, hover, forward flight and what makes helicopters different.',
    category: 'Aerodynamics',
    level: 'Advanced',
    rating: 4.5,
    ratingCount: 2100,
    iconKey: 'rotor',
    instructor: 'Dr. Naveed Anwar',
    instructorTitle: 'Rotorcraft Researcher',
    learn: [
      'Momentum and blade element theory',
      'Hover and forward flight performance',
      'Rotor dynamics and control',
    ],
    chapters: [
      _ch('ro1', 'Rotor Basics', [
        'Rotorcraft types',
        'Momentum theory',
        'Blade element theory',
        'Quiz: Basics'
      ]),
      _ch('ro2', 'Performance', [
        'Hover power',
        'Forward flight',
        'Autorotation',
        'Quiz: Performance'
      ]),
      _ch('ro3', 'Dynamics and Control', [
        'Blade flapping',
        'Swashplate control',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-cfd',
    title: 'CFD for Aerospace Engineers',
    description:
        'Simulate airflow around wings and bodies: meshing, solvers and results.',
    category: 'Programming',
    level: 'Advanced',
    rating: 4.6,
    ratingCount: 2800,
    iconKey: 'cfd',
    instructor: 'Dr. Hira Nawaz',
    instructorTitle: 'CFD Engineer',
    learn: [
      'Governing equations and discretisation',
      'Meshing and boundary conditions',
      'Validating CFD against wind tunnel data',
    ],
    chapters: [
      _ch('cd1', 'CFD Foundations', [
        'Navier-Stokes equations',
        'Finite volume method',
        'Turbulence models',
        'Quiz: Foundations'
      ]),
      _ch('cd2', 'Meshing', [
        'Mesh types',
        'Boundary layer mesh',
        'Mesh quality',
        'Quiz: Meshing'
      ]),
      _ch('cd3', 'Simulation Project', [
        'Set up airfoil case',
        'Run and monitor',
        'Post-process results',
        'Final quiz'
      ]),
    ],
  ),
  _Def(
    id: 'c-python-aero',
    title: 'Python for Aerospace Engineers',
    description:
        'Learn Python by solving aerospace problems: plots, simulation and data.',
    category: 'Programming',
    level: 'Beginner',
    rating: 4.9,
    ratingCount: 15300,
    iconKey: 'code',
    instructor: 'Eng. Ali Hassan',
    instructorTitle: 'Flight Software Engineer',
    learn: [
      'Python basics and NumPy',
      'Plot lift and drag curves with Matplotlib',
      'Simulate simple flight dynamics',
    ],
    chapters: [
      _ch('py1', 'Python Basics', [
        'Variables and types',
        'Loops and functions',
        'Mini code: Unit converter',
        'Quiz: Basics'
      ]),
      _ch('py2', 'NumPy and Plots', [
        'Arrays with NumPy',
        'Plot with Matplotlib',
        'Mini code: Lift curve',
        'Quiz: NumPy'
      ]),
      _ch('py3', 'Flight Simulation', [
        'Equations of motion',
        'Projectile and glide',
        'Mini code: Glide simulator',
        'Final quiz'
      ]),
    ],
  ),
];
