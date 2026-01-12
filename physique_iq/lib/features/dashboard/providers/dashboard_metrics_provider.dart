import 'package:flutter/material.dart';

import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';
import '../../workout/providers/workout_provider.dart';

class DashboardMetricsProvider extends ChangeNotifier {
  final WorkoutProvider workoutProvider;
  
  DashboardMetricsProvider({required this.workoutProvider}) {
    workoutProvider.addListener(_onWorkoutsUpdated);
  }
  
  @override
  void dispose() {
    workoutProvider.removeListener(_onWorkoutsUpdated);
    super.dispose();
  }
  
  void _onWorkoutsUpdated() {
    notifyListeners();
  }
  
  /// Calculate muscle volumes for the current week
  Map<MuscleGroup, int> calculateMuscleVolumes() {
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1)); // Monday at 00:00:00
    final weekEnd = weekStart.add(const Duration(days: 7));
    
    final thisWeekWorkouts = workoutProvider.workouts.where((w) {
      return w.date.isAfter(weekStart) && w.date.isBefore(weekEnd);
    }).toList();
    
    final Map<MuscleGroup, int> volumeData = {};
    
    for (final workout in thisWeekWorkouts) {
      for (final exercise in workout.exercises) {
        final primaryMuscle = exercise.exercise.primaryMuscle;
        final setCount = exercise.sets.where((s) => !s.isWarmup).length;
        
        volumeData[primaryMuscle] = (volumeData[primaryMuscle] ?? 0) + setCount;
        
        // Count secondary muscles with half weight
        for (final secondaryMuscle in exercise.exercise.secondaryMuscles) {
          volumeData[secondaryMuscle] = (volumeData[secondaryMuscle] ?? 0) + (setCount ~/ 2);
        }
      }
    }
    
    return volumeData;
  }
  
  /// Calculate muscle progression by comparing current week vs last week
  Map<MuscleGroup, ProgressionType> calculateMuscleProgression() {
    final now = DateTime.now();
    
    // Current week
    final currentWeekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final currentWeekEnd = currentWeekStart.add(const Duration(days: 7));
    
    // Last week
    final lastWeekStart = currentWeekStart.subtract(const Duration(days: 7));
    final lastWeekEnd = currentWeekStart;
    
    final currentWeekWorkouts = workoutProvider.workouts.where((w) {
      return w.date.isAfter(currentWeekStart) && w.date.isBefore(currentWeekEnd);
    }).toList();
    
    final lastWeekWorkouts = workoutProvider.workouts.where((w) {
      return w.date.isAfter(lastWeekStart) && w.date.isBefore(lastWeekEnd);
    }).toList();
    
    // Calculate volumes for both weeks
    final currentVolumes = _calculateVolumesForWorkouts(currentWeekWorkouts);
    final lastVolumes = _calculateVolumesForWorkouts(lastWeekWorkouts);
    
    final Map<MuscleGroup, ProgressionType> progression = {};
    
    // Only compare muscles that were trained this week
    for (final muscle in currentVolumes.keys) {
      final currentSets = currentVolumes[muscle] ?? 0;
      final lastSets = lastVolumes[muscle] ?? 0;
      
      if (currentSets == 0) {
        progression[muscle] = ProgressionType.none;
      } else if (lastSets == 0) {
        progression[muscle] = ProgressionType.steady;
      } else {
        final change = (currentSets - lastSets) / lastSets;
        if (change > 0.15) {
          progression[muscle] = ProgressionType.improving;
        } else if (change < -0.15) {
          progression[muscle] = ProgressionType.declining;
        } else {
          progression[muscle] = ProgressionType.steady;
        }
      }
    }
    
    return progression;
  }
  
  Map<MuscleGroup, int> _calculateVolumesForWorkouts(List<Workout> workouts) {
    final Map<MuscleGroup, int> volumeData = {};
    
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        final primaryMuscle = exercise.exercise.primaryMuscle;
        final setCount = exercise.sets.where((s) => !s.isWarmup).length;
        
        volumeData[primaryMuscle] = (volumeData[primaryMuscle] ?? 0) + setCount;
        
        for (final secondaryMuscle in exercise.exercise.secondaryMuscles) {
          volumeData[secondaryMuscle] = (volumeData[secondaryMuscle] ?? 0) + (setCount ~/ 2);
        }
      }
    }
    
    return volumeData;
  }
  
  /// Get weekly volume history for the past 7 days
  List<double> getWeeklyVolumeHistory() {
    final now = DateTime.now();
    final List<double> dailyVolumes = List.filled(7, 0.0);
    
    for (final workout in workoutProvider.workouts) {
      final daysDiff = now.difference(workout.date).inDays;
      if (daysDiff >= 0 && daysDiff < 7) {
        final index = 6 - daysDiff; // Most recent at the end
        dailyVolumes[index] += workout.totalVolume;
      }
    }
    
    return dailyVolumes;
  }
  
  /// Get date labels for the past 7 days
  List<String> getWeeklyDateLabels() {
    final now = DateTime.now();
    final List<String> labels = [];
    
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      labels.add(_getDayLabel(date.weekday));
    }
    
    return labels;
  }
  
  String _getDayLabel(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return '';
    }
  }

  // ==========================================
  // HEATMAP DATA AGGREGATION
  // ==========================================

  Future<Map<DateTime, int>> getActivityHeatmapData(DateTime start, DateTime end) async {
    final Map<DateTime, int> heatmapData = {};

    // 1. Workouts (High intensity)
    // Score: 1 workout = 5 points
    for (final workout in workoutProvider.workouts) {
      if (workout.date.isAfter(start) && workout.date.isBefore(end)) {
        final dateKey = DateTime(workout.date.year, workout.date.month, workout.date.day);
        heatmapData[dateKey] = (heatmapData[dateKey] ?? 0) + 5;
      }
    }

    // 2. Cardio (Moderate intensity)
    // Score: 30 minutes = 3 points
    try {
      final cardioSessions = await DatabaseHelper.instance.getCardioSessions(limit: 100);
      for (final session in cardioSessions) {
        if (session.date.isAfter(start) && session.date.isBefore(end)) {
          final dateKey = DateTime(session.date.year, session.date.month, session.date.day);
          final int points = (session.duration.inMinutes / 10).round(); // Explicitly typed as int
          heatmapData[dateKey] = (heatmapData[dateKey] ?? 0) + points;
        }
      }
    } catch (e) {
      debugPrint('Error loading cardio for heatmap: $e');
    }

    // Normalize: Clamp scores between 1 and 10 for the heatmap color scale
    final normalizedData = <DateTime, int>{};
    heatmapData.forEach((key, value) {
      normalizedData[key] = value.clamp(1, 10);
    });

    return normalizedData;
  }
}
