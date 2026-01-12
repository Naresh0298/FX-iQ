import 'package:flutter/material.dart';

import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';

class ExerciseProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Exercise> _exercises = [];
  bool _isLoading = false;

  List<Exercise> get exercises => _exercises;
  bool get isLoading => _isLoading;

  Future<void> loadExercises() async {
    _isLoading = true;
    notifyListeners();

    _exercises = await _db.getAllExercises();
    
    _isLoading = false;
    notifyListeners();
  }
  
  Future<void> addCustomExercise(Exercise exercise) async {
    await _db.addCustomExercise(exercise);
    _exercises.add(exercise);
    // Sort by name
    _exercises.sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  List<Exercise> getByMuscle(MuscleGroup muscle) {
    return _exercises.where((e) => e.primaryMuscle == muscle).toList();
  }

  List<Exercise> getByEquipment(EquipmentType equipment) {
    return _exercises.where((e) => e.equipment == equipment).toList();
  }

  Exercise? getById(String id) {
    try {
      return _exercises.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Get exercises matching a search query
  List<Exercise> search(String query) {
    if (query.isEmpty) return _exercises;
    final lower = query.toLowerCase();
    return _exercises.where((e) => 
      e.name.toLowerCase().contains(lower) ||
      e.primaryMuscle.displayName.toLowerCase().contains(lower)
    ).toList();
  }
}
