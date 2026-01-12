import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/algorithms/progressive_overload.dart';
import '../../../core/data/sample_workouts.dart';
import '../../../core/data/initial_exercises.dart';

class WorkoutProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ProgressiveOverloadEngine _overloadEngine = ProgressiveOverloadEngine();
  
  List<Workout> _workouts = [];
  Workout? _activeWorkout;
  bool _isLoading = false;
  bool _isInitialized = false;
  DateTime _workoutStartTime = DateTime.now();

  List<Workout> get workouts => _workouts;
  Workout? get activeWorkout => _activeWorkout;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get hasActiveWorkout => _activeWorkout != null;

  Future<void> loadWorkouts({bool syncFromCloud = true}) async {
    _isLoading = true;
    notifyListeners();

    // 1. Load from local database first (fast)
    _workouts = await _db.getWorkouts();
    
    _isLoading = false;
    _isInitialized = true;
    notifyListeners();

    // 2. Then sync from Firestore in background (if user is logged in)
    if (syncFromCloud && FirebaseAuth.instance.currentUser != null) {
      await _syncFromFirestore();
    }
  }

  Future<void> _syncFromFirestore() async {
    try {
      debugPrint('📥 Syncing workouts from Firestore...');
      final cloudWorkouts = await FirestoreService.instance.getWorkouts();
      
      if (cloudWorkouts.isEmpty) {
        debugPrint('No workouts found in Firestore');
        return;
      }
      
      int newWorkoutsCount = 0;
      
      // Merge cloud data into local database
      for (final workoutData in cloudWorkouts) {
        // Check if workout exists locally by ID
        final existsLocally = _workouts.any((w) => w.id == workoutData['id']);
        
        if (!existsLocally) {
          // Parse workout from Firestore data
          final workout = await _parseWorkoutFromFirestore(workoutData);
          
          // Save to local database
          await _db.saveWorkout(workout);
          for (final ex in workout.exercises) {
            await _db.saveWorkoutExercise(ex);
          }
          newWorkoutsCount++;
        }
      }
      
      if (newWorkoutsCount > 0) {
        // Reload from local DB to get merged data
        _workouts = await _db.getWorkouts();
        notifyListeners();
        debugPrint('✅ Sync complete: $newWorkoutsCount new workouts synced');
      } else {
        debugPrint('✅ Sync complete: All workouts up to date');
      }
    } catch (e) {
      debugPrint('❌ Sync error: $e');
    }
  }

  Future<Workout> _parseWorkoutFromFirestore(Map<String, dynamic> data) async {
    // Load all exercises from database
    final allExercises = await _db.getAllExercises();
    
    // Parse exercises
    final exercisesData = data['exercises'] as List? ?? [];
    final exercisesList = <WorkoutExercise>[];
    
    for (final exData in exercisesData) {
      final exercise = allExercises.firstWhere(
        (e) => e.id == exData['exerciseId'],
        orElse: () => allExercises.first, // Fallback
      );
      
      final sets = (exData['sets'] as List? ?? []).map((setData) {
        return ExerciseSet.fromMap(setData as Map<String, dynamic>);
      }).toList();
      
      exercisesList.add(WorkoutExercise(
        id: exData['id'] as String,
        workoutId: data['id'] as String,
        exercise: exercise,
        orderIndex: exData['orderIndex'] as int,
        sets: sets,
      ));
    }
    
    return Workout(
      id: data['id'] as String,
      name: data['name'] as String,
      date: DateTime.parse(data['date'] as String),
      exercises: exercisesList,
      duration: Duration(minutes: data['duration'] as int? ?? 0),
      notes: data['notes'] as String?,
    );
  }

  /// Start a new workout session
  void startWorkout(String name) {
    _workoutStartTime = DateTime.now();
    _activeWorkout = Workout(
      id: const Uuid().v4(),
      name: name,
      date: _workoutStartTime,
      exercises: [],
    );
    notifyListeners();
  }

  /// Update workout title
  void updateWorkoutTitle(String newTitle) {
    if (_activeWorkout == null) return;
    
    _activeWorkout = Workout(
      id: _activeWorkout!.id,
      name: newTitle,
      date: _activeWorkout!.date,
      exercises: _activeWorkout!.exercises,
      duration: DateTime.now().difference(_workoutStartTime),
      notes: _activeWorkout!.notes,
    );
    notifyListeners();
  }

  /// Add an exercise to the active workout
  void addExercise(Exercise exercise) {
    if (_activeWorkout == null) return;

    final workoutExercise = WorkoutExercise(
      id: const Uuid().v4(),
      workoutId: _activeWorkout!.id,
      exercise: exercise,
      sets: [],
      orderIndex: _activeWorkout!.exercises.length,
    );

    final updatedExercises = [..._activeWorkout!.exercises, workoutExercise];
    _activeWorkout = Workout(
      id: _activeWorkout!.id,
      name: _activeWorkout!.name,
      date: _activeWorkout!.date,
      exercises: updatedExercises,
      duration: DateTime.now().difference(_workoutStartTime),
      notes: _activeWorkout!.notes,
    );
    notifyListeners();
  }

  /// Add a set to an exercise in the active workout
  void addSet({
    required String workoutExerciseId,
    required double weight,
    required int reps,
    int? rpe,
    bool isWarmup = false,
    bool isBodyWeight = false,
  }) {
    if (_activeWorkout == null) return;

    final exerciseIndex = _activeWorkout!.exercises
        .indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return;

    final exercise = _activeWorkout!.exercises[exerciseIndex];
    final newSet = ExerciseSet(
      id: const Uuid().v4(),
      workoutExerciseId: workoutExerciseId,
      setNumber: exercise.sets.length + 1,
      weight: weight,
      reps: reps,
      rpe: rpe,
      isWarmup: isWarmup,
      isBodyWeight: isBodyWeight,
    );

    final updatedSets = [...exercise.sets, newSet];
    final updatedExercise = WorkoutExercise(
      id: exercise.id,
      workoutId: exercise.workoutId,
      exercise: exercise.exercise,
      sets: updatedSets,
      orderIndex: exercise.orderIndex,
    );

    final updatedExercises = [..._activeWorkout!.exercises];
    updatedExercises[exerciseIndex] = updatedExercise;

    _activeWorkout = Workout(
      id: _activeWorkout!.id,
      name: _activeWorkout!.name,
      date: _activeWorkout!.date,
      exercises: updatedExercises,
      duration: DateTime.now().difference(_workoutStartTime),
      notes: _activeWorkout!.notes,
    );
    notifyListeners();
  }

  /// Remove a set
  void removeSet(String workoutExerciseId, String setId) {
    if (_activeWorkout == null) return;

    final exerciseIndex = _activeWorkout!.exercises
        .indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return;

    final exercise = _activeWorkout!.exercises[exerciseIndex];
    final updatedSets = exercise.sets.where((s) => s.id != setId).toList();
    
    // Renumber sets
    final renumberedSets = <ExerciseSet>[];
    for (int i = 0; i < updatedSets.length; i++) {
      final s = updatedSets[i];
      renumberedSets.add(ExerciseSet(
        id: s.id,
        workoutExerciseId: s.workoutExerciseId,
        setNumber: i + 1,
        weight: s.weight,
        reps: s.reps,
        rpe: s.rpe,
        isWarmup: s.isWarmup,
        isBodyWeight: s.isBodyWeight,
      ));
    }

    final updatedExercise = WorkoutExercise(
      id: exercise.id,
      workoutId: exercise.workoutId,
      exercise: exercise.exercise,
      sets: renumberedSets,
      orderIndex: exercise.orderIndex,
    );

    final updatedExercises = [..._activeWorkout!.exercises];
    updatedExercises[exerciseIndex] = updatedExercise;

    _activeWorkout = Workout(
      id: _activeWorkout!.id,
      name: _activeWorkout!.name,
      date: _activeWorkout!.date,
      exercises: updatedExercises,
      duration: DateTime.now().difference(_workoutStartTime),
      notes: _activeWorkout!.notes,
    );
    notifyListeners();
  }

  /// Duplicate the last set of an exercise
  void duplicateLastSet(String workoutExerciseId) {
    if (_activeWorkout == null) return;
    
    final exerciseIndex = _activeWorkout!.exercises
        .indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return;

    final exercise = _activeWorkout!.exercises[exerciseIndex];
    if (exercise.sets.isEmpty) return;

    final lastSet = exercise.sets.last;
    addSet(
      workoutExerciseId: workoutExerciseId,
      weight: lastSet.weight,
      reps: lastSet.reps,
      rpe: lastSet.rpe,
      isWarmup: lastSet.isWarmup,
      isBodyWeight: lastSet.isBodyWeight,
    );
  }

  /// Finish and save the active workout
  Future<void> finishWorkout() async {
    if (_activeWorkout == null) return;

    final finalWorkout = Workout(
      id: _activeWorkout!.id,
      name: _activeWorkout!.name,
      date: _activeWorkout!.date,
      exercises: _activeWorkout!.exercises,
      duration: DateTime.now().difference(_workoutStartTime),
      notes: _activeWorkout!.notes,
    );

    // Save workout to local database
    await _db.saveWorkout(finalWorkout);
    
    // Save each exercise and its sets
    for (final exercise in finalWorkout.exercises) {
      await _db.saveWorkoutExercise(exercise);
    }

    // Sync to Firebase (if user is logged in)
    try {
      await FirestoreService.instance.saveWorkout(finalWorkout);
      debugPrint('Workout synced to Firebase');
    } catch (e) {
      debugPrint('Failed to sync workout to Firebase: $e');
      // Continue anyway - local save succeeded
    }

    _workouts.insert(0, finalWorkout);
    _activeWorkout = null;
    notifyListeners();
  }

  /// Cancel active workout without saving
  void cancelWorkout() {
    _activeWorkout = null;
    notifyListeners();
  }

  /// Delete a workout
  Future<void> deleteWorkout(String workoutId) async {
    // Delete from database (implement in database_helper if needed)
    await _db.deleteWorkout(workoutId);
    
    // Remove from local list
    _workouts.removeWhere((w) => w.id == workoutId);
    notifyListeners();
  }

  Future<ProgressionSuggestion> getProgressionSuggestion(String exerciseId, int targetReps, {PhysiqueGoal? goal}) async {
    List<ExerciseSet> currentSets = [];
    
    if (_activeWorkout != null) {
      try {
        final exercise = _activeWorkout!.exercises.firstWhere(
          (e) => e.exercise.id == exerciseId,
        );
        currentSets = exercise.sets;
      } catch (_) {
        // Exercise not found in active workout
      }
    }

    return await _overloadEngine.analyzeExercise(
      exerciseId: exerciseId,
      targetReps: targetReps,
      currentSets: currentSets,
      goal: goal ?? PhysiqueGoal.muscleGain,
    );
  }


  Future<List<Map<String, dynamic>>> getExerciseHistory(String exerciseId) async {
    return await _db.getExerciseHistory(exerciseId, limit: 100);
  }

  Future<double?> getPreviousVolume(String exerciseId, DateTime beforeDate) async {
    final history = await _db.getExerciseHistory(exerciseId, limit: 20); // Get last 20 sets
    // Group by date
    final Map<String, double> volumeByDate = {};
    
    for (final record in history) {
      final dateStr = record['date'] as String;
      final date = DateTime.parse(dateStr);
      
      // Skip if date is same or after beforeDate
      // Compare just ymd to be safe?
      if (date.isAfter(beforeDate) || date.isAtSameMomentAs(beforeDate)) {
        continue;
      }

      final isBodyWeight = (record['isBodyWeight'] as int?) == 1;
      final weight = (record['weight'] as num).toDouble();
      final reps = (record['reps'] as int);
      
      final vol = isBodyWeight ? 0.0 : (weight * reps);
      
      volumeByDate[dateStr] = (volumeByDate[dateStr] ?? 0) + vol;
    }

    if (volumeByDate.isEmpty) return null;

    // Sort dates desc
    final sortedDates = volumeByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));
      
    // Return volume of most recent date
    return volumeByDate[sortedDates.first];
  }

  /// Update a set in a saved workout
  Future<Workout?> updateSavedSet({
    required String workoutId,
    required String workoutExerciseId,
    required ExerciseSet updatedSet,
  }) async {
    await _db.updateExerciseSet(updatedSet);
    
    // Update local list
    final workoutIndex = _workouts.indexWhere((w) => w.id == workoutId);
    if (workoutIndex == -1) return null;

    final workout = _workouts[workoutIndex];
    final exerciseIndex = workout.exercises.indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return null;

    final exercise = workout.exercises[exerciseIndex];
    final setIndex = exercise.sets.indexWhere((s) => s.id == updatedSet.id);
    if (setIndex == -1) return null;

    final updatedSets = [...exercise.sets];
    updatedSets[setIndex] = updatedSet;

    final updatedExercise = WorkoutExercise(
      id: exercise.id,
      workoutId: exercise.workoutId,
      exercise: exercise.exercise,
      sets: updatedSets,
      orderIndex: exercise.orderIndex,
    );

    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = updatedExercise;

    final updatedWorkout = Workout(
      id: workout.id,
      name: workout.name,
      date: workout.date,
      exercises: updatedExercises,
      duration: workout.duration,
      notes: workout.notes,
    );

    _workouts[workoutIndex] = updatedWorkout;
    notifyListeners();
    return updatedWorkout;
  }

  /// Delete a set from a saved workout
  Future<Workout?> deleteSavedSet({
    required String workoutId,
    required String workoutExerciseId,
    required String setId,
  }) async {
    await _db.deleteExerciseSet(setId);
    
    // Update local list
    final workoutIndex = _workouts.indexWhere((w) => w.id == workoutId);
    if (workoutIndex == -1) return null;

    final workout = _workouts[workoutIndex];
    final exerciseIndex = workout.exercises.indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return null;

    final exercise = workout.exercises[exerciseIndex];
    final updatedSets = exercise.sets.where((s) => s.id != setId).toList();
    
    // Renumber sets
    final renumberedSets = <ExerciseSet>[];
    for (int i = 0; i < updatedSets.length; i++) {
      final s = updatedSets[i];
      renumberedSets.add(ExerciseSet(
        id: s.id,
        workoutExerciseId: s.workoutExerciseId,
        setNumber: i + 1,
        weight: s.weight,
        reps: s.reps,
        rpe: s.rpe,
        isWarmup: s.isWarmup,
        isBodyWeight: s.isBodyWeight,
      ));
      // Update set number in DB
      await _db.updateExerciseSet(renumberedSets.last);
    }

    final updatedExercise = WorkoutExercise(
      id: exercise.id,
      workoutId: exercise.workoutId,
      exercise: exercise.exercise,
      sets: renumberedSets,
      orderIndex: exercise.orderIndex,
    );

    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = updatedExercise;

    final updatedWorkout = Workout(
      id: workout.id,
      name: workout.name,
      date: workout.date,
      exercises: updatedExercises,
      duration: workout.duration,
      notes: workout.notes,
    );

    _workouts[workoutIndex] = updatedWorkout;
    notifyListeners();
    return updatedWorkout;
  }

  /// Add a new set to a saved workout
  Future<Workout?> addSavedSet({
    required String workoutId,
    required String workoutExerciseId,
    required double weight,
    required int reps,
    int? rpe,
    bool isWarmup = false,
    bool isBodyWeight = false,
  }) async {
    final workoutIndex = _workouts.indexWhere((w) => w.id == workoutId);
    if (workoutIndex == -1) return null;

    final workout = _workouts[workoutIndex];
    final exerciseIndex = workout.exercises.indexWhere((e) => e.id == workoutExerciseId);
    if (exerciseIndex == -1) return null;

    final exercise = workout.exercises[exerciseIndex];
    
    final newSet = ExerciseSet(
      id: const Uuid().v4(),
      workoutExerciseId: workoutExerciseId,
      setNumber: exercise.sets.length + 1,
      weight: weight,
      reps: reps,
      rpe: rpe,
      isWarmup: isWarmup,
      isBodyWeight: isBodyWeight,
    );

    await _db.addExerciseSet(newSet);

    final updatedSets = [...exercise.sets, newSet];
    final updatedExercise = WorkoutExercise(
      id: exercise.id,
      workoutId: exercise.workoutId,
      exercise: exercise.exercise,
      sets: updatedSets,
      orderIndex: exercise.orderIndex,
    );

    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = updatedExercise;

    final updatedWorkout = Workout(
      id: workout.id,
      name: workout.name,
      date: workout.date,
      exercises: updatedExercises,
      duration: workout.duration,
      notes: workout.notes,
    );

    _workouts[workoutIndex] = updatedWorkout;
    notifyListeners();
    return updatedWorkout;
  }

  /// Update saved workout name/notes  
  Future<Workout?> updateSavedWorkout({
    required String workoutId,
    String? name,
    String? notes,
  }) async {
    final workoutIndex = _workouts.indexWhere((w) => w.id == workoutId);
    if (workoutIndex == -1) return null;

    final workout = _workouts[workoutIndex];
    final updatedWorkout = Workout(
      id: workout.id,
      name: name ?? workout.name,
      date: workout.date,
      exercises: workout.exercises,
      duration: workout.duration,
      notes: notes ?? workout.notes,
    );

    await _db.updateWorkout(updatedWorkout);
    _workouts[workoutIndex] = updatedWorkout;
    notifyListeners();
    return updatedWorkout;
  }

  /// Seed sample workouts for AI testing
  Future<void> seedSampleWorkouts() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Clear existing measurements for clean slate
      await _db.deleteAllWorkouts();

      // Ensure all standard exercises exist in DB to prevent foreign key/join failures
      final initialExercises = getInitialExercises();
      for (final exercise in initialExercises) {
        await _db.addCustomExercise(exercise);
      }

      final workouts = [
        ...SampleWorkoutGenerator.generatePreviousWeekWorkouts(),
        ...SampleWorkoutGenerator.generateWeekOfWorkouts(),
      ];

      for (final workout in workouts) {
        await _db.saveWorkout(workout);
        for (final exercise in workout.exercises) {
          // Ensure workoutId is linked
          final linkedExercise = WorkoutExercise(
            id: exercise.id,
            workoutId: workout.id,
            exercise: exercise.exercise,
            sets: exercise.sets,
            orderIndex: exercise.orderIndex,
          );
          
          // Also link sets
          final linkedSets = exercise.sets.map((s) => ExerciseSet(
            id: s.id,
            workoutExerciseId: linkedExercise.id,
            setNumber: s.setNumber,
            weight: s.weight,
            reps: s.reps,
            rpe: s.rpe,
            isWarmup: s.isWarmup,
            isBodyWeight: s.isBodyWeight,
          )).toList();
          
          final finalExercise = WorkoutExercise(
            id: linkedExercise.id,
            workoutId: linkedExercise.workoutId,
            exercise: linkedExercise.exercise,
            sets: linkedSets,
            orderIndex: linkedExercise.orderIndex,
          );

          await _db.saveWorkoutExercise(finalExercise);
        }
      }

      // Reload workouts to reflect changes
      await loadWorkouts();
    } catch (e) {
      debugPrint('Error seeding workouts: $e');
      _isLoading = false;
      notifyListeners();
    }
  }
}
