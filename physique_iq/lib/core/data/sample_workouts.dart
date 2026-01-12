import 'package:uuid/uuid.dart';
import '../models/models.dart';

/// Generates a week of sample workout data for testing AI suggestions
/// 
/// Creates realistic progressive overload patterns where user is:
/// - Making progress on some exercises (ready to increase weight)
/// - Plateaued on others (needs variation suggestions)
/// - Maintaining on others (keep current approach)
class SampleWorkoutGenerator {
  static const _uuid = Uuid();
  
  /// Generate a week of sample workouts
  static List<Workout> generateWeekOfWorkouts() {
    final now = DateTime.now();
    final workouts = <Workout>[];
    
    // Day 1 (4 days ago): Push Day
    workouts.add(_createPushDay(now.subtract(const Duration(days: 4))));
    
    // Day 2 (3 days ago): Pull Day  
    workouts.add(_createPullDay(now.subtract(const Duration(days: 3))));
    
    // Day 3 (2 days ago): Leg Day
    workouts.add(_createLegDay(now.subtract(const Duration(days: 2))));
    
    // Day 4 (yesterday): Upper Body
    workouts.add(_createUpperDay(now.subtract(const Duration(days: 1))));
    
    return workouts;
  }
  
  /// Generate last week's workouts (for comparison)
  static List<Workout> generatePreviousWeekWorkouts() {
    final now = DateTime.now();
    final workouts = <Workout>[];
    
    // Previous week - slightly lower weights to show progression
    workouts.add(_createPushDay(now.subtract(const Duration(days: 11)), weightMultiplier: 0.95));
    workouts.add(_createPullDay(now.subtract(const Duration(days: 10)), weightMultiplier: 0.95));
    workouts.add(_createLegDay(now.subtract(const Duration(days: 9)), weightMultiplier: 0.95));
    workouts.add(_createUpperDay(now.subtract(const Duration(days: 8)), weightMultiplier: 0.95));
    
    return workouts;
  }
  
  static Workout _createPushDay(DateTime date, {double weightMultiplier = 1.0}) {
    final workoutId = _uuid.v4();
    return Workout(
      id: workoutId,
      name: 'Push Day',
      date: date,
      duration: const Duration(minutes: 65),
      exercises: [
        _createWorkoutExercise(
          exerciseId: 'chest_1', // Barbell Bench Press
          exercise: Exercise(
            id: 'chest_1',
            name: 'Barbell Bench Press',
            primaryMuscle: MuscleGroup.chest,
            secondaryMuscles: [MuscleGroup.frontDelts, MuscleGroup.triceps],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 60 * weightMultiplier, reps: 12, rpe: 6, isWarmup: true),
            _createSet(weight: 80 * weightMultiplier, reps: 8, rpe: 7),
            _createSet(weight: 85 * weightMultiplier, reps: 8, rpe: 8),
            _createSet(weight: 85 * weightMultiplier, reps: 7, rpe: 9),
            _createSet(weight: 85 * weightMultiplier, reps: 6, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'chest_2', // Incline Dumbbell Press
          exercise: Exercise(
            id: 'chest_2',
            name: 'Incline Dumbbell Press',
            primaryMuscle: MuscleGroup.chest,
            secondaryMuscles: [MuscleGroup.frontDelts],
            equipment: EquipmentType.dumbbell,
            resistanceCurve: ResistanceCurve.flat,
          ),
          sets: [
            _createSet(weight: 28 * weightMultiplier, reps: 10, rpe: 7),
            _createSet(weight: 28 * weightMultiplier, reps: 10, rpe: 8),
            _createSet(weight: 28 * weightMultiplier, reps: 9, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'shoulders_1', // Overhead Press
          exercise: Exercise(
            id: 'shoulders_1',
            name: 'Overhead Press (OHP)',
            primaryMuscle: MuscleGroup.frontDelts,
            secondaryMuscles: [MuscleGroup.triceps],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 40 * weightMultiplier, reps: 8, rpe: 7),
            _createSet(weight: 45 * weightMultiplier, reps: 8, rpe: 8),
            _createSet(weight: 45 * weightMultiplier, reps: 7, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'arms_5', // Tricep Pushdown
          exercise: Exercise(
            id: 'arms_5',
            name: 'Tricep Pushdown (Cable)',
            primaryMuscle: MuscleGroup.triceps,
            secondaryMuscles: [],
            equipment: EquipmentType.cable,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 25 * weightMultiplier, reps: 12, rpe: 7),
            _createSet(weight: 25 * weightMultiplier, reps: 12, rpe: 8),
            _createSet(weight: 25 * weightMultiplier, reps: 11, rpe: 9),
          ],
        ),
      ],
    );
  }
  
  static Workout _createPullDay(DateTime date, {double weightMultiplier = 1.0}) {
    final workoutId = _uuid.v4();
    return Workout(
      id: workoutId,
      name: 'Pull Day',
      date: date,
      duration: const Duration(minutes: 60),
      exercises: [
        _createWorkoutExercise(
          exerciseId: 'back_2', // Barbell Deadlift
          exercise: Exercise(
            id: 'back_2',
            name: 'Barbell Deadlift',
            primaryMuscle: MuscleGroup.back,
            secondaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.traps],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 80 * weightMultiplier, reps: 8, rpe: 6, isWarmup: true),
            _createSet(weight: 120 * weightMultiplier, reps: 5, rpe: 7),
            _createSet(weight: 140 * weightMultiplier, reps: 5, rpe: 8),
            _createSet(weight: 140 * weightMultiplier, reps: 5, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'back_3', // Bent Over Barbell Row
          exercise: Exercise(
            id: 'back_3',
            name: 'Bent Over Barbell Row',
            primaryMuscle: MuscleGroup.back,
            secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.lats],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.descending,
          ),
          sets: [
            _createSet(weight: 70 * weightMultiplier, reps: 8, rpe: 7),
            _createSet(weight: 70 * weightMultiplier, reps: 8, rpe: 8),
            _createSet(weight: 70 * weightMultiplier, reps: 7, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'back_4', // Lat Pulldown
          exercise: Exercise(
            id: 'back_4',
            name: 'Lat Pulldown',
            primaryMuscle: MuscleGroup.lats,
            secondaryMuscles: [MuscleGroup.biceps],
            equipment: EquipmentType.cable,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 55 * weightMultiplier, reps: 10, rpe: 7),
            _createSet(weight: 55 * weightMultiplier, reps: 10, rpe: 8),
            _createSet(weight: 55 * weightMultiplier, reps: 9, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'arms_1', // Barbell Curl
          exercise: Exercise(
            id: 'arms_1',
            name: 'Barbell Curl',
            primaryMuscle: MuscleGroup.biceps,
            secondaryMuscles: [MuscleGroup.forearms],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.bell,
          ),
          sets: [
            _createSet(weight: 30 * weightMultiplier, reps: 12, rpe: 7),
            _createSet(weight: 30 * weightMultiplier, reps: 12, rpe: 8),
            _createSet(weight: 30 * weightMultiplier, reps: 11, rpe: 9),
          ],
        ),
      ],
    );
  }
  
  static Workout _createLegDay(DateTime date, {double weightMultiplier = 1.0}) {
    final workoutId = _uuid.v4();
    return Workout(
      id: workoutId,
      name: 'Leg Day',
      date: date,
      duration: const Duration(minutes: 70),
      exercises: [
        _createWorkoutExercise(
          exerciseId: 'legs_1', // Barbell Squat
          exercise: Exercise(
            id: 'legs_1',
            name: 'Barbell Squat',
            primaryMuscle: MuscleGroup.quads,
            secondaryMuscles: [MuscleGroup.glutes, MuscleGroup.back],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 60 * weightMultiplier, reps: 10, rpe: 5, isWarmup: true),
            _createSet(weight: 100 * weightMultiplier, reps: 8, rpe: 7),
            _createSet(weight: 110 * weightMultiplier, reps: 6, rpe: 8),
            _createSet(weight: 110 * weightMultiplier, reps: 6, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'legs_2', // Leg Press
          exercise: Exercise(
            id: 'legs_2',
            name: 'Leg Press',
            primaryMuscle: MuscleGroup.quads,
            secondaryMuscles: [MuscleGroup.glutes],
            equipment: EquipmentType.machine,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 180 * weightMultiplier, reps: 10, rpe: 7),
            _createSet(weight: 200 * weightMultiplier, reps: 10, rpe: 8),
            _createSet(weight: 200 * weightMultiplier, reps: 9, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'legs_6', // Romanian Deadlift
          exercise: Exercise(
            id: 'legs_6',
            name: 'Romanian Deadlift',
            primaryMuscle: MuscleGroup.hamstrings,
            secondaryMuscles: [MuscleGroup.glutes, MuscleGroup.back],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.bell,
          ),
          sets: [
            _createSet(weight: 80 * weightMultiplier, reps: 10, rpe: 7),
            _createSet(weight: 80 * weightMultiplier, reps: 10, rpe: 8),
            _createSet(weight: 80 * weightMultiplier, reps: 9, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'legs_3', // Leg Extension (substituted for calf raise)
          exercise: Exercise(
            id: 'legs_3',
            name: 'Leg Extension',
            primaryMuscle: MuscleGroup.quads,
            secondaryMuscles: [],
            equipment: EquipmentType.machine,
            resistanceCurve: ResistanceCurve.descending,
          ),
          sets: [
            _createSet(weight: 60 * weightMultiplier, reps: 15, rpe: 7),
            _createSet(weight: 60 * weightMultiplier, reps: 15, rpe: 8),
            _createSet(weight: 60 * weightMultiplier, reps: 14, rpe: 9),
          ],
        ),
      ],
    );
  }
  
  static Workout _createUpperDay(DateTime date, {double weightMultiplier = 1.0}) {
    final workoutId = _uuid.v4();
    return Workout(
      id: workoutId,
      name: 'Upper Body',
      date: date,
      duration: const Duration(minutes: 55),
      exercises: [
        _createWorkoutExercise(
          exerciseId: 'chest_1', // Barbell Bench Press
          exercise: Exercise(
            id: 'chest_1',
            name: 'Barbell Bench Press',
            primaryMuscle: MuscleGroup.chest,
            secondaryMuscles: [MuscleGroup.frontDelts, MuscleGroup.triceps],
            equipment: EquipmentType.barbell,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            // Slightly better performance than 4 days ago - ready to progress!
            _createSet(weight: 60 * weightMultiplier, reps: 12, rpe: 6, isWarmup: true),
            _createSet(weight: 85 * weightMultiplier, reps: 8, rpe: 7),
            _createSet(weight: 85 * weightMultiplier, reps: 8, rpe: 8),
            _createSet(weight: 85 * weightMultiplier, reps: 8, rpe: 8), // Hit target!
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'back_1', // Pull-ups
          exercise: Exercise(
            id: 'back_1',
            name: 'Pull-ups',
            primaryMuscle: MuscleGroup.lats,
            secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.back],
            equipment: EquipmentType.bodyweight,
            resistanceCurve: ResistanceCurve.descending,
          ),
          sets: [
            _createSet(weight: 0, reps: 10, rpe: 7, isBodyWeight: true),
            _createSet(weight: 0, reps: 9, rpe: 8, isBodyWeight: true),
            _createSet(weight: 0, reps: 8, rpe: 9, isBodyWeight: true),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'shoulders_3', // Dumbbell Lateral Raise
          exercise: Exercise(
            id: 'shoulders_3',
            name: 'Dumbbell Lateral Raise',
            primaryMuscle: MuscleGroup.lateralDelts,
            secondaryMuscles: [],
            equipment: EquipmentType.dumbbell,
            resistanceCurve: ResistanceCurve.descending,
          ),
          sets: [
            _createSet(weight: 10 * weightMultiplier, reps: 15, rpe: 7),
            _createSet(weight: 10 * weightMultiplier, reps: 15, rpe: 8),
            _createSet(weight: 10 * weightMultiplier, reps: 14, rpe: 9),
          ],
        ),
        _createWorkoutExercise(
          exerciseId: 'back_7', // Face Pulls
          exercise: Exercise(
            id: 'back_7',
            name: 'Face Pulls',
            primaryMuscle: MuscleGroup.rearDelts,
            secondaryMuscles: [MuscleGroup.traps, MuscleGroup.back],
            equipment: EquipmentType.cable,
            resistanceCurve: ResistanceCurve.ascending,
          ),
          sets: [
            _createSet(weight: 20 * weightMultiplier, reps: 15, rpe: 7),
            _createSet(weight: 20 * weightMultiplier, reps: 15, rpe: 8),
            _createSet(weight: 20 * weightMultiplier, reps: 15, rpe: 8),
          ],
        ),
      ],
    );
  }
  
  static WorkoutExercise _createWorkoutExercise({
    required String exerciseId,
    required Exercise exercise,
    required List<ExerciseSet> sets,
  }) {
    return WorkoutExercise(
      id: _uuid.v4(),
      workoutId: '', // Will be set when saving
      exercise: exercise,
      orderIndex: 0,
      sets: sets,
    );
  }
  
  static ExerciseSet _createSet({
    required double weight,
    required int reps,
    required int rpe,
    bool isWarmup = false,
    bool isBodyWeight = false,
  }) {
    return ExerciseSet(
      id: _uuid.v4(),
      workoutExerciseId: '', // Will be set when saving
      setNumber: 0, // Will be set when saving
      weight: weight,
      reps: reps,
      rpe: rpe,
      isWarmup: isWarmup,
      isBodyWeight: isBodyWeight,
    );
  }
}
