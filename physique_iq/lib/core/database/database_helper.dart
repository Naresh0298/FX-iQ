import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';
import '../data/initial_exercises.dart';


class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('physique_iq.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 5, // Bumped to 5 to ensure schema integrity
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // V1 -> V2 changes
      await db.execute('ALTER TABLE user_profile ADD COLUMN customFocusAreas TEXT');
      await db.execute('ALTER TABLE user_profile ADD COLUMN trainingDaysPerWeek INTEGER DEFAULT 4');
      await db.execute('ALTER TABLE user_profile ADD COLUMN trackCardio INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE user_profile ADD COLUMN trackSleep INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE user_profile ADD COLUMN trackSteps INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE user_profile ADD COLUMN connectedWatch INTEGER');
      await _createHealthTables(db);
    }
    
    if (oldVersion < 3) {
      // V2 -> V3 changes
      try {
        await db.execute('ALTER TABLE user_profile ADD COLUMN gender INTEGER DEFAULT 0');
        await db.execute('ALTER TABLE user_profile ADD COLUMN trainingStyle INTEGER DEFAULT 0');
      } catch (e) {}
      
      try {
        await db.execute('ALTER TABLE exercises ADD COLUMN isCustom INTEGER DEFAULT 0');
      } catch (e) {}
      
      try {
        await db.execute('ALTER TABLE exercise_sets ADD COLUMN isBodyWeight INTEGER DEFAULT 0');
      } catch (e) {}

      await _seedAdditionalExercises(db);
    }

    if (oldVersion < 4) {
      // V3 -> V4 changes
      try {
        await db.execute('ALTER TABLE user_profile ADD COLUMN currentWeight REAL');
        await db.execute('ALTER TABLE user_profile ADD COLUMN goalWeight REAL');
      } catch (e) {}
      
      await db.execute('''
        CREATE TABLE IF NOT EXISTS weight_entries (
          id TEXT PRIMARY KEY,
          date TEXT NOT NULL,
          weight REAL NOT NULL,
          notes TEXT
        )
      ''');
    }
    
    if (oldVersion < 5) {
      // V4 -> V5: Ensure currentWeight/goalWeight exist (retry migration)
      try {
        await db.execute('ALTER TABLE user_profile ADD COLUMN currentWeight REAL');
      } catch (e) { /* Column likely exists */ }
      
      try {
        await db.execute('ALTER TABLE user_profile ADD COLUMN goalWeight REAL');
      } catch (e) { /* Column likely exists */ }
    }
  }

  Future<void> _createHealthTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cardio_sessions (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        type INTEGER NOT NULL,
        duration INTEGER NOT NULL,
        distanceKm REAL,
        caloriesBurned INTEGER,
        avgHeartRate INTEGER,
        maxHeartRate INTEGER,
        notes TEXT
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_records (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        bedTime TEXT NOT NULL,
        wakeTime TEXT NOT NULL,
        totalSleep INTEGER NOT NULL,
        deepSleep INTEGER,
        remSleep INTEGER,
        lightSleep INTEGER,
        sleepScore INTEGER,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_health (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL UNIQUE,
        steps INTEGER NOT NULL,
        distanceKm REAL,
        caloriesBurned INTEGER,
        restingHeartRate INTEGER,
        hrvMs INTEGER,
        recoveryScore INTEGER,
        source TEXT
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    // User Profile
    await db.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        gender INTEGER DEFAULT 0,
        height REAL NOT NULL,
        weight REAL NOT NULL,
        currentWeight REAL,
        goalWeight REAL,
        experienceLevel INTEGER NOT NULL,
        trainingStyle INTEGER DEFAULT 0,
        physiqueGoal INTEGER NOT NULL,
        focusAreas TEXT,
        customFocusAreas TEXT,
        trainingDaysPerWeek INTEGER DEFAULT 4,
        trackCardio INTEGER DEFAULT 0,
        trackSleep INTEGER DEFAULT 0,
        trackSteps INTEGER DEFAULT 0,
        connectedWatch INTEGER,
        createdAt TEXT NOT NULL
      )
    ''');

    // Exercises
    await db.execute('''
      CREATE TABLE exercises (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        primaryMuscle INTEGER NOT NULL,
        secondaryMuscles TEXT,
        equipment INTEGER NOT NULL,
        resistanceCurve INTEGER NOT NULL,
        imageUrl TEXT,
        instructions TEXT,
        isCustom INTEGER DEFAULT 0
      )
    ''');

    // Workouts
    await db.execute('''
      CREATE TABLE workouts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        date TEXT NOT NULL,
        duration INTEGER,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_exercises (
        id TEXT PRIMARY KEY,
        workoutId TEXT NOT NULL,
        exerciseId TEXT NOT NULL,
        orderIndex INTEGER NOT NULL,
        FOREIGN KEY (workoutId) REFERENCES workouts (id),
        FOREIGN KEY (exerciseId) REFERENCES exercises (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE exercise_sets (
        id TEXT PRIMARY KEY,
        workoutExerciseId TEXT NOT NULL,
        setNumber INTEGER NOT NULL,
        weight REAL NOT NULL,
        reps INTEGER NOT NULL,
        rpe INTEGER,
        isWarmup INTEGER DEFAULT 0,
        isDropSet INTEGER DEFAULT 0,
        isBodyWeight INTEGER DEFAULT 0,
        FOREIGN KEY (workoutExerciseId) REFERENCES workout_exercises (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE progress_photos (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        imagePath TEXT NOT NULL,
        notes TEXT,
        weight REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE weekly_volume (
        id TEXT PRIMARY KEY,
        weekStart TEXT NOT NULL,
        muscleGroup INTEGER NOT NULL,
        totalSets INTEGER NOT NULL,
        totalVolume REAL NOT NULL
      )
    ''');

    // Weight tracking
    await db.execute('''
      CREATE TABLE weight_entries (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        weight REAL NOT NULL,
        notes TEXT
      )
    ''');
    
    await _createHealthTables(db);
    await _seedExercises(db);
  }

  // ==========================================
  // WEIGHT TRACKING
  // ==========================================

  Future<void> saveWeightEntry(WeightEntry entry) async {
    final db = await database;
    
    // Check if an entry already exists for this date (ignoring time)
    // We assume entry.date is stored as ISO8601. 
    // To match "same day", we can check the date string prefix "YYYY-MM-DD"
    final dateStr = entry.date.toIso8601String().split('T')[0];
    
    final existing = await db.rawQuery(
      "SELECT * FROM weight_entries WHERE date LIKE ?",
      ['$dateStr%']
    );
    
    if (existing.isNotEmpty) {
      // Update existing
      final id = existing.first['id'] as String;
      await db.update(
        'weight_entries',
        entry.toMap(), // This might have a new ID, but we want to keep the old one or just replace
        where: 'id = ?',
        whereArgs: [id],
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      // Wait, if we use entry.toMap(), it uses entry.id. 
      // If we want to overwrite the entry for that day, we should probably update the ID too 
      // or just update the fields. 
      // Safer: Delete old, Insert new. OR Update with new weight using OLD ID.
      
      // Let's use the new entry but force the ID to match the existing one if we want to preserve history?
      // Actually, simplest is to just delete the old one and insert the new one
      await db.delete('weight_entries', where: 'id = ?', whereArgs: [id]);
    }
    
    await db.insert(
      'weight_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<WeightEntry>> getWeightEntries({int limit = 30}) async {
    final db = await database;
    final maps = await db.query(
      'weight_entries',
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((map) => WeightEntry.fromMap(map)).toList();
  }
  
  Future<WeightEntry?> getLatestWeightEntry() async {
    final entries = await getWeightEntries(limit: 1);
    return entries.isNotEmpty ? entries.first : null;
  }

  Future<void> deleteWeightEntry(String id) async {
    final db = await database;
    await db.delete(
      'weight_entries',
      where: 'id = ?',
      whereArgs: [id],
    );
  }



  Future<void> _seedExercises(Database db) async {
    final exercises = getInitialExercises();
    for (final exercise in exercises) {
      await db.insert('exercises', exercise.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _seedAdditionalExercises(Database db) async {
    // Only running during upgrade
    await _seedExercises(db);
  }

  // User Profile operations
  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert(
      'user_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final maps = await db.query('user_profile', limit: 1);
    if (maps.isEmpty) return null;
    return UserProfile.fromMap(maps.first);
  }

  // Exercise operations
  Future<List<Exercise>> getAllExercises() async {
    final db = await database;
    final maps = await db.query('exercises', orderBy: 'name ASC');
    return maps.map((map) => Exercise.fromMap(map)).toList();
  }

  Future<List<Exercise>> getExercisesByMuscle(MuscleGroup muscle) async {
    final db = await database;
    final maps = await db.query(
      'exercises',
      where: 'primaryMuscle = ?',
      whereArgs: [muscle.index],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Exercise.fromMap(map)).toList();
  }
  
  // Custom exercise creation
  Future<void> addCustomExercise(Exercise exercise) async {
    final db = await database;
    await db.insert(
      'exercises', 
      exercise.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace
    );
  }

  // Workout operations
  Future<void> deleteAllWorkouts() async {
    final db = await database;
    // Cascade delete manually since SQLite foreign keys might not cascade if not configured
    await db.delete('exercise_sets');
    await db.delete('workout_exercises');
    await db.delete('workouts');
  }

  Future<void> saveWorkout(Workout workout) async {
    final db = await database;
    await db.insert(
      'workouts',
      workout.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Workout>> getWorkouts({int limit = 50}) async {
    final db = await database;
    final maps = await db.query(
      'workouts',
      orderBy: 'date DESC',
      limit: limit,
    );
    
    List<Workout> workouts = [];
    for (final map in maps) {
      final exercises = await getWorkoutExercises(map['id'] as String);
      workouts.add(Workout.fromMap(map, exercises));
    }
    return workouts;
  }

  Future<List<WorkoutExercise>> getWorkoutExercises(String workoutId) async {
    final db = await database;
    // Select we.id as instanceId to avoid collision with e.id (both are 'id')
    final maps = await db.rawQuery('''
      SELECT we.id as instanceId, we.workoutId, we.orderIndex, e.* 
      FROM workout_exercises we
      JOIN exercises e ON we.exerciseId = e.id
      WHERE we.workoutId = ?
      ORDER BY we.orderIndex
    ''', [workoutId]);
    
    List<WorkoutExercise> exercises = [];
    for (final map in maps) {
      final instanceId = map['instanceId'] as String;
      final sets = await getExerciseSets(instanceId);
      
      exercises.add(WorkoutExercise(
        id: instanceId,
        workoutId: workoutId,
        exercise: Exercise.fromMap(map),
        sets: sets,
        orderIndex: map['orderIndex'] as int,
      ));
    }
    return exercises;
  }

  Future<List<ExerciseSet>> getExerciseSets(String workoutExerciseId) async {
    final db = await database;
    final maps = await db.query(
      'exercise_sets',
      where: 'workoutExerciseId = ?',
      whereArgs: [workoutExerciseId],
      orderBy: 'setNumber',
    );
    return maps.map((map) => ExerciseSet.fromMap(map)).toList();
  }

  Future<void> saveWorkoutExercise(WorkoutExercise workoutExercise) async {
    final db = await database;
    await db.insert('workout_exercises', {
      'id': workoutExercise.id,
      'workoutId': workoutExercise.workoutId,
      'exerciseId': workoutExercise.exercise.id,
      'orderIndex': workoutExercise.orderIndex,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    for (final set in workoutExercise.sets) {
      await db.insert('exercise_sets', set.toMap(), 
        conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Get last N sessions for an exercise
  Future<List<Map<String, dynamic>>> getExerciseHistory(String exerciseId, {int limit = 5}) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT w.date, es.weight, es.reps, es.rpe, es.isBodyWeight
      FROM exercise_sets es
      JOIN workout_exercises we ON es.workoutExerciseId = we.id
      JOIN workouts w ON we.workoutId = w.id
      WHERE we.exerciseId = ?
      ORDER BY w.date DESC, es.setNumber
      LIMIT ?
    ''', [exerciseId, limit * 5]);
  }

  // Weekly volume calculation
  Future<Map<MuscleGroup, double>> getWeeklyVolume(DateTime weekStart) async {
    final db = await database;
    final weekEnd = weekStart.add(const Duration(days: 7));
    
    final results = await db.rawQuery('''
      SELECT e.primaryMuscle, SUM(CASE WHEN es.isBodyWeight = 1 THEN 0 ELSE es.weight * es.reps END) as volume
      FROM exercise_sets es
      JOIN workout_exercises we ON es.workoutExerciseId = we.id
      JOIN exercises e ON we.exerciseId = e.id
      JOIN workouts w ON we.workoutId = w.id
      WHERE w.date >= ? AND w.date < ?
      GROUP BY e.primaryMuscle
    ''', [weekStart.toIso8601String(), weekEnd.toIso8601String()]);

    Map<MuscleGroup, double> volumeMap = {};
    for (final row in results) {
      final muscle = MuscleGroup.values[row['primaryMuscle'] as int];
      volumeMap[muscle] = (row['volume'] as num).toDouble();
    }
    return volumeMap;
  }

  // Cardio operations
  Future<List<CardioSession>> getCardioSessions({int limit = 50}) async {
    final db = await database;
    final maps = await db.query(
      'cardio_sessions',
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((map) => CardioSession.fromMap(map)).toList();
  }

  Future<void> deleteCardioSession(String id) async {
    final db = await database;
    await db.delete(
      'cardio_sessions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteWorkout(String id) async {
    final db = await database;
    
    // Get workout exercises to delete their sets
    final workoutExercises = await db.query(
      'workout_exercises',
      where: 'workoutId = ?',
      whereArgs: [id],
    );
    
    // Delete sets for each exercise
    for (final we in workoutExercises) {
      await db.delete(
        'exercise_sets',
        where: 'workoutExerciseId = ?',
        whereArgs: [we['id']],
      );
    }
    
    // Delete workout exercises
    await db.delete(
      'workout_exercises',
      where: 'workoutId = ?',
      whereArgs: [id],
    );
    
    // Delete the workout itself
    await db.delete(
      'workouts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Update a single exercise set
  Future<void> updateExerciseSet(ExerciseSet set) async {
    final db = await database;
    await db.update(
      'exercise_sets',
      set.toMap(),
      where: 'id = ?',
      whereArgs: [set.id],
    );
  }

  // Get daily health entries for a date range
  Future<List<DailyHealth>> getDailyHealthEntries(DateTime start, DateTime end) async {
    final db = await database;
    final results = await db.query(
      'daily_health',
      where: 'date >= ? AND date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
    );
    return results.map((map) => DailyHealth.fromMap(map)).toList();
  }

  // Delete a single exercise set
  Future<void> deleteExerciseSet(String setId) async {
    final db = await database;
    await db.delete(
      'exercise_sets',
      where: 'id = ?',
      whereArgs: [setId],
    );
  }

  // Add a new exercise set
  Future<void> addExerciseSet(ExerciseSet set) async {
    final db = await database;
    await db.insert(
      'exercise_sets',
      set.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Update workout details (name, notes)
  Future<void> updateWorkout(Workout workout) async {
    final db = await database;
    await db.update(
      'workouts',
      workout.toMap(),
      where: 'id = ?',
      whereArgs: [workout.id],
    );
  }

  Future<void> saveProgressPhoto(ProgressPhoto photo) async {
    final db = await database;
    await db.insert('progress_photos', photo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ProgressPhoto>> getProgressPhotos() async {
    final db = await database;
    final maps = await db.query('progress_photos', orderBy: 'date DESC');
    return maps.map((map) => ProgressPhoto.fromMap(map)).toList();
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}
