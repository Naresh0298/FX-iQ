/// Core data models for PhysiqueIQ

// User Profile
class UserProfile {
  final String id;
  final String name;
  final Gender gender;
  final double height; // in cm
  final double weight; // in kg (initial weight)
  final double? currentWeight; // in kg (for progress tracking)
  final double? goalWeight; // in kg (target weight)
  final double weeklyWeightChangeRate; // kg/week: 0.25, 0.5, or 1.0
  final ExperienceLevel experienceLevel;
  final TrainingStyle trainingStyle;
  final PhysiqueGoal physiqueGoal;
  final List<MuscleGroup> focusAreas;
  final List<String> customFocusAreas; // User-defined focus areas
  final int trainingDaysPerWeek; // 1-7
  final bool trackCardio;
  final bool trackSleep;
  final bool trackSteps;
  final WatchBrand? connectedWatch;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.gender,
    required this.height,
    required this.weight,
    this.currentWeight,
    this.goalWeight,
    this.weeklyWeightChangeRate = 0.5, // Default: moderate (0.5 kg/week)
    required this.experienceLevel,
    required this.trainingStyle,
    required this.physiqueGoal,
    this.focusAreas = const [],
    this.customFocusAreas = const [],
    this.trainingDaysPerWeek = 4,
    this.trackCardio = false,
    this.trackSleep = false,
    this.trackSteps = false,
    this.connectedWatch,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'gender': gender.index,
    'height': height,
    'weight': weight,
    'currentWeight': currentWeight,
    'goalWeight': goalWeight,
    'weeklyWeightChangeRate': weeklyWeightChangeRate,
    'experienceLevel': experienceLevel.index,
    'trainingStyle': trainingStyle.index,
    'physiqueGoal': physiqueGoal.index,
    'focusAreas': focusAreas.map((e) => e.index).toList().join(','),
    'customFocusAreas': customFocusAreas.join('|'),
    'trainingDaysPerWeek': trainingDaysPerWeek,
    'trackCardio': trackCardio ? 1 : 0,
    'trackSleep': trackSleep ? 1 : 0,
    'trackSteps': trackSteps ? 1 : 0,
    'connectedWatch': connectedWatch?.index,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    id: map['id'],
    name: map['name'],
    gender: map['gender'] != null ? Gender.values[map['gender']] : Gender.male,
    height: map['height'],
    weight: map['weight'],
    currentWeight: map['currentWeight'],
    goalWeight: map['goalWeight'],
    weeklyWeightChangeRate: map['weeklyWeightChangeRate'] ?? 0.5,
    experienceLevel: ExperienceLevel.values[map['experienceLevel']],
    trainingStyle: map['trainingStyle'] != null 
        ? TrainingStyle.values[map['trainingStyle']] 
        : TrainingStyle.weightLifting,
    physiqueGoal: PhysiqueGoal.values[map['physiqueGoal']],
    focusAreas: (map['focusAreas'] as String)
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => MuscleGroup.values[int.parse(e)])
        .toList(),
    customFocusAreas: (map['customFocusAreas'] as String?)
        ?.split('|')
        .where((e) => e.isNotEmpty)
        .toList() ?? [],
    trainingDaysPerWeek: map['trainingDaysPerWeek'] ?? 4,
    trackCardio: map['trackCardio'] == 1,
    trackSleep: map['trackSleep'] == 1,
    trackSteps: map['trackSteps'] == 1,
    connectedWatch: map['connectedWatch'] != null 
        ? WatchBrand.values[map['connectedWatch']] 
        : null,
    createdAt: DateTime.parse(map['createdAt']),
  );
}

// Smartwatch brands
enum WatchBrand {
  appleWatch,
  fitbit,
  coros,
  garmin,
  samsung,
  googleFit,
}

enum Gender {
  male,
  female,
}

enum ExperienceLevel {
  beginner,    // < 1 year
  intermediate, // 1-3 years
  advanced,    // 3-5 years
  elite,       // 5+ years
}

enum TrainingStyle {
  weightLifting,
  powerlifting,
  calisthenics,
  cardioFocused,
  hybrid, // Cross-training
  yoga,
}

enum PhysiqueGoal {
  mensPhysique,     // V-taper, 3D delts, small waist
  classicPhysique,  // Symmetry, proportions, classic lines
  bodybuilding,     // Maximum size and conditioning
  wellness,         // Lower body focus, curves
  generalFitness,   // Overall health
  strength,         // Max strength focus
  fatLoss,          // Weight loss focus
  muscleGain,       // Hypertrophy focus
}

enum ProgressionType {
  none,
  steady,
  improving,
  declining, // or high fatigue
}

// Muscle Groups
enum MuscleGroup {
  chest,
  back,
  lateralDelts,  // Side delts - key for 3D look
  frontDelts,
  rearDelts,
  biceps,
  triceps,
  forearms,
  quads,
  hamstrings,
  glutes,
  calves,
  abs,
  obliques,
  traps,
  lats,
}

extension MuscleGroupExtension on MuscleGroup {
  String get displayName {
    switch (this) {
      case MuscleGroup.chest: return 'Chest';
      case MuscleGroup.back: return 'Back';
      case MuscleGroup.lateralDelts: return 'Side Delts';
      case MuscleGroup.frontDelts: return 'Front Delts';
      case MuscleGroup.rearDelts: return 'Rear Delts';
      case MuscleGroup.biceps: return 'Biceps';
      case MuscleGroup.triceps: return 'Triceps';
      case MuscleGroup.forearms: return 'Forearms';
      case MuscleGroup.quads: return 'Quads';
      case MuscleGroup.hamstrings: return 'Hamstrings';
      case MuscleGroup.glutes: return 'Glutes';
      case MuscleGroup.calves: return 'Calves';
      case MuscleGroup.abs: return 'Abs';
      case MuscleGroup.obliques: return 'Obliques';
      case MuscleGroup.traps: return 'Traps';
      case MuscleGroup.lats: return 'Lats';
    }
  }
}

// Exercise
class Exercise {
  final String id;
  final String name;
  final MuscleGroup primaryMuscle;
  final List<MuscleGroup> secondaryMuscles;
  final EquipmentType equipment;
  final ResistanceCurve resistanceCurve;
  final String? imageUrl;
  final String? instructions;
  final bool isCustom;

  Exercise({
    required this.id,
    required this.name,
    required this.primaryMuscle,
    this.secondaryMuscles = const [],
    required this.equipment,
    required this.resistanceCurve,
    this.imageUrl,
    this.instructions,
    this.isCustom = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'primaryMuscle': primaryMuscle.index,
    'secondaryMuscles': secondaryMuscles.map((e) => e.index).toList().join(','),
    'equipment': equipment.index,
    'resistanceCurve': resistanceCurve.index,
    'imageUrl': imageUrl,
    'instructions': instructions,
    'isCustom': isCustom ? 1 : 0,
  };

  factory Exercise.fromMap(Map<String, dynamic> map) => Exercise(
    id: map['id'],
    name: map['name'],
    primaryMuscle: MuscleGroup.values[map['primaryMuscle']],
    secondaryMuscles: (map['secondaryMuscles'] as String)
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => MuscleGroup.values[int.parse(e)])
        .toList(),
    equipment: EquipmentType.values[map['equipment']],
    resistanceCurve: ResistanceCurve.values[map['resistanceCurve']],
    imageUrl: map['imageUrl'],
    instructions: map['instructions'],
    isCustom: map['isCustom'] == 1,
  );
}

enum EquipmentType {
  barbell,
  dumbbell,
  cable,
  machine,
  bodyweight,
  kettlebell,
  bands,
  smithMachine,
  other,
}

enum ResistanceCurve {
  ascending,  // Easier at bottom, harder at top (e.g., squats)
  descending, // Harder at bottom, easier at top (e.g., curls)
  bell,       // Hardest in middle (e.g., cable flyes)
  flat,       // Consistent resistance (machines)
}

// Workout Session
class Workout {
  final String id;
  final String name;
  final DateTime date;
  final List<WorkoutExercise> exercises;
  final Duration duration;
  final String? notes;

  Workout({
    required this.id,
    required this.name,
    required this.date,
    this.exercises = const [],
    this.duration = Duration.zero,
    this.notes,
  });

  double get totalVolume {
    return exercises.fold(0.0, (sum, ex) => sum + ex.volumeLoad);
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'date': date.toIso8601String(),
    'duration': duration.inSeconds,
    'notes': notes,
  };

  factory Workout.fromMap(Map<String, dynamic> map, List<WorkoutExercise> exercises) => Workout(
    id: map['id'],
    name: map['name'],
    date: DateTime.parse(map['date']),
    exercises: exercises,
    duration: Duration(seconds: map['duration'] ?? 0),
    notes: map['notes'],
  );
}

// Exercise within a workout
class WorkoutExercise {
  final String id;
  final String workoutId;
  final Exercise exercise;
  final List<ExerciseSet> sets;
  final int orderIndex;

  WorkoutExercise({
    required this.id,
    required this.workoutId,
    required this.exercise,
    this.sets = const [],
    required this.orderIndex,
  });

  double get volumeLoad {
    return sets.fold(0.0, (sum, set) => sum + (set.isBodyWeight ? 0 : set.weight * set.reps));
  }
}

// Individual Set
class ExerciseSet {
  final String id;
  final String workoutExerciseId;
  final int setNumber;
  final double weight;
  final int reps;
  final int? rpe; // Rate of Perceived Exertion (1-10)
  final bool isWarmup;
  final bool isDropSet;
  final bool isBodyWeight;

  ExerciseSet({
    required this.id,
    required this.workoutExerciseId,
    required this.setNumber,
    required this.weight,
    required this.reps,
    this.rpe,
    this.isWarmup = false,
    this.isDropSet = false,
    this.isBodyWeight = false,
  });

  double get volumeLoad => isBodyWeight ? 0 : weight * reps;

  Map<String, dynamic> toMap() => {
    'id': id,
    'workoutExerciseId': workoutExerciseId,
    'setNumber': setNumber,
    'weight': weight,
    'reps': reps,
    'rpe': rpe,
    'isWarmup': isWarmup ? 1 : 0,
    'isDropSet': isDropSet ? 1 : 0,
    'isBodyWeight': isBodyWeight ? 1 : 0,
  };

  factory ExerciseSet.fromMap(Map<String, dynamic> map) => ExerciseSet(
    id: map['id'],
    workoutExerciseId: map['workoutExerciseId'],
    setNumber: map['setNumber'],
    weight: map['weight'],
    reps: map['reps'],
    rpe: map['rpe'],
    isWarmup: map['isWarmup'] == 1,
    isDropSet: map['isDropSet'] == 1,
    isBodyWeight: map['isBodyWeight'] == 1,
  );
}

// Progress Photo
class ProgressPhoto {
  final String id;
  final DateTime date;
  final String imagePath;
  final String? notes;
  final double? weight;

  ProgressPhoto({
    required this.id,
    required this.date,
    required this.imagePath,
    this.notes,
    this.weight,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'imagePath': imagePath,
    'notes': notes,
    'weight': weight,
  };

  factory ProgressPhoto.fromMap(Map<String, dynamic> map) => ProgressPhoto(
    id: map['id'],
    date: DateTime.parse(map['date']),
    imagePath: map['imagePath'],
    notes: map['notes'],
    weight: map['weight'],
  );
}

// ============ HEALTH & CARDIO MODELS ============

// Cardio Session (running, cycling, etc.)
class CardioSession {
  final String id;
  final DateTime date;
  final CardioType type;
  final Duration duration;
  final double? distanceKm;
  final int? caloriesBurned;
  final int? avgHeartRate;
  final int? maxHeartRate;
  final String? notes;

  CardioSession({
    required this.id,
    required this.date,
    required this.type,
    required this.duration,
    this.distanceKm,
    this.caloriesBurned,
    this.avgHeartRate,
    this.maxHeartRate,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'type': type.index,
    'duration': duration.inSeconds,
    'distanceKm': distanceKm,
    'caloriesBurned': caloriesBurned,
    'avgHeartRate': avgHeartRate,
    'maxHeartRate': maxHeartRate,
    'notes': notes,
  };

  factory CardioSession.fromMap(Map<String, dynamic> map) => CardioSession(
    id: map['id'],
    date: DateTime.parse(map['date']),
    type: CardioType.values[map['type']],
    duration: Duration(seconds: map['duration']),
    distanceKm: map['distanceKm'],
    caloriesBurned: map['caloriesBurned'],
    avgHeartRate: map['avgHeartRate'],
    maxHeartRate: map['maxHeartRate'],
    notes: map['notes'],
  );
}

enum CardioType {
  running,
  walking,
  cycling,
  swimming,
  rowing,
  elliptical,
  stairClimber,
  hiit,
  other,
}

extension CardioTypeExtension on CardioType {
  String get displayName {
    switch (this) {
      case CardioType.running: return 'Running';
      case CardioType.walking: return 'Walking';
      case CardioType.cycling: return 'Cycling';
      case CardioType.swimming: return 'Swimming';
      case CardioType.rowing: return 'Rowing';
      case CardioType.elliptical: return 'Elliptical';
      case CardioType.stairClimber: return 'Stair Climber';
      case CardioType.hiit: return 'HIIT';
      case CardioType.other: return 'Other';
    }
  }

  String get icon {
    switch (this) {
      case CardioType.running: return '🏃';
      case CardioType.walking: return '🚶';
      case CardioType.cycling: return '🚴';
      case CardioType.swimming: return '🏊';
      case CardioType.rowing: return '🚣';
      case CardioType.elliptical: return '🏋️';
      case CardioType.stairClimber: return '🪜';
      case CardioType.hiit: return '⚡';
      case CardioType.other: return '💪';
    }
  }
}

// Sleep Record
class SleepRecord {
  final String id;
  final DateTime date;
  final DateTime bedTime;
  final DateTime wakeTime;
  final Duration totalSleep;
  final Duration? deepSleep;
  final Duration? remSleep;
  final Duration? lightSleep;
  final int? sleepScore; // 0-100
  final String? notes;

  SleepRecord({
    required this.id,
    required this.date,
    required this.bedTime,
    required this.wakeTime,
    required this.totalSleep,
    this.deepSleep,
    this.remSleep,
    this.lightSleep,
    this.sleepScore,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'bedTime': bedTime.toIso8601String(),
    'wakeTime': wakeTime.toIso8601String(),
    'totalSleep': totalSleep.inMinutes,
    'deepSleep': deepSleep?.inMinutes,
    'remSleep': remSleep?.inMinutes,
    'lightSleep': lightSleep?.inMinutes,
    'sleepScore': sleepScore,
    'notes': notes,
  };

  factory SleepRecord.fromMap(Map<String, dynamic> map) => SleepRecord(
    id: map['id'],
    date: DateTime.parse(map['date']),
    bedTime: DateTime.parse(map['bedTime']),
    wakeTime: DateTime.parse(map['wakeTime']),
    totalSleep: Duration(minutes: map['totalSleep']),
    deepSleep: map['deepSleep'] != null ? Duration(minutes: map['deepSleep']) : null,
    remSleep: map['remSleep'] != null ? Duration(minutes: map['remSleep']) : null,
    lightSleep: map['lightSleep'] != null ? Duration(minutes: map['lightSleep']) : null,
    sleepScore: map['sleepScore'],
    notes: map['notes'],
  );
}

// Daily Health Data (steps, recovery, etc.)
class DailyHealth {
  final String id;
  final DateTime date;
  final int steps;
  final double? distanceKm;
  final int? caloriesBurned;
  final int? restingHeartRate;
  final int? hrvMs; // Heart Rate Variability
  final int? recoveryScore; // 0-100
  final String? source; // Which watch/app provided the data

  DailyHealth({
    required this.id,
    required this.date,
    required this.steps,
    this.distanceKm,
    this.caloriesBurned,
    this.restingHeartRate,
    this.hrvMs,
    this.recoveryScore,
    this.source,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'steps': steps,
    'distanceKm': distanceKm,
    'caloriesBurned': caloriesBurned,
    'restingHeartRate': restingHeartRate,
    'hrvMs': hrvMs,
    'recoveryScore': recoveryScore,
    'source': source,
  };

  factory DailyHealth.fromMap(Map<String, dynamic> map) => DailyHealth(
    id: map['id'],
    date: DateTime.parse(map['date']),
    steps: map['steps'],
    distanceKm: map['distanceKm'],
    caloriesBurned: map['caloriesBurned'],
    restingHeartRate: map['restingHeartRate'],
    hrvMs: map['hrvMs'],
    recoveryScore: map['recoveryScore'],
    source: map['source'],
  );
}

extension WatchBrandExtension on WatchBrand {
  String get displayName {
    switch (this) {
      case WatchBrand.appleWatch: return 'Apple Watch';
      case WatchBrand.fitbit: return 'Fitbit';
      case WatchBrand.coros: return 'COROS';
      case WatchBrand.garmin: return 'Garmin';
      case WatchBrand.samsung: return 'Samsung Galaxy';
      case WatchBrand.googleFit: return 'Google Fit';
    }
  }

  String get iconPath {
    switch (this) {
      case WatchBrand.appleWatch: return '⌚';
      case WatchBrand.fitbit: return '⌚';
      case WatchBrand.coros: return '⌚';
      case WatchBrand.garmin: return '⌚';
      case WatchBrand.samsung: return '⌚';
      case WatchBrand.googleFit: return '📱';
    }
  }
}

// Weight Entry
class WeightEntry {
  final String id;
  final DateTime date;
  final double weight;
  final String? notes;

  WeightEntry({
    required this.id,
    required this.date,
    required this.weight,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'weight': weight,
    'notes': notes,
  };

  factory WeightEntry.fromMap(Map<String, dynamic> map) => WeightEntry(
    id: map['id'],
    date: DateTime.parse(map['date']),
    weight: map['weight'],
    notes: map['notes'],
  );
}
