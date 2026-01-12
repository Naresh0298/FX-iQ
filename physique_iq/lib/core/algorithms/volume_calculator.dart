import '../models/models.dart';

/// Volume Load Calculator
/// 
/// Calculates weekly volume for muscles and provides insights
class VolumeCalculator {
  
  /// Calculate total volume load for a workout
  /// Volume = Sets × Reps × Weight
  static double calculateWorkoutVolume(Workout workout) {
    return workout.exercises.fold(0.0, (sum, exercise) {
      return sum + exercise.sets.fold(0.0, (setSum, set) {
        if (set.isWarmup) return setSum; // Exclude warmups
        return setSum + (set.weight * set.reps);
      });
    });
  }

  /// Calculate volume per muscle group from a workout
  static Map<MuscleGroup, VolumeData> calculateMuscleVolume(Workout workout) {
    Map<MuscleGroup, VolumeData> volumeMap = {};

    for (final exercise in workout.exercises) {
      final muscle = exercise.exercise.primaryMuscle;
      
      int sets = 0;
      double volume = 0;
      
      for (final set in exercise.sets) {
        if (!set.isWarmup) {
          sets++;
          volume += set.weight * set.reps;
        }
      }

      if (volumeMap.containsKey(muscle)) {
        volumeMap[muscle] = VolumeData(
          sets: volumeMap[muscle]!.sets + sets,
          volume: volumeMap[muscle]!.volume + volume,
        );
      } else {
        volumeMap[muscle] = VolumeData(sets: sets, volume: volume);
      }

      // Add partial volume to secondary muscles (50%)
      for (final secondaryMuscle in exercise.exercise.secondaryMuscles) {
        final secondaryVolume = volume * 0.5;
        if (volumeMap.containsKey(secondaryMuscle)) {
          volumeMap[secondaryMuscle] = VolumeData(
            sets: volumeMap[secondaryMuscle]!.sets,
            volume: volumeMap[secondaryMuscle]!.volume + secondaryVolume,
          );
        } else {
          volumeMap[secondaryMuscle] = VolumeData(sets: 0, volume: secondaryVolume);
        }
      }
    }

    return volumeMap;
  }

  /// Get volume intensity level for heatmap coloring
  static VolumeIntensity getIntensityLevel(int weeklySets) {
    if (weeklySets == 0) return VolumeIntensity.none;
    if (weeklySets < 6) return VolumeIntensity.low;
    if (weeklySets < 12) return VolumeIntensity.medium;
    if (weeklySets < 20) return VolumeIntensity.high;
    return VolumeIntensity.max;
  }

  /// Check if muscle is undertrained or overtrained
  static VolumeStatus analyzeVolumeStatus(int weeklySets, MuscleGroup muscle) {
    // Optimal weekly set ranges per muscle group (based on research)
    final optimalRanges = {
      MuscleGroup.chest: (min: 10, max: 20),
      MuscleGroup.back: (min: 10, max: 20),
      MuscleGroup.lateralDelts: (min: 12, max: 22), // Higher for 3D look
      MuscleGroup.frontDelts: (min: 6, max: 12),
      MuscleGroup.rearDelts: (min: 8, max: 16),
      MuscleGroup.biceps: (min: 8, max: 16),
      MuscleGroup.triceps: (min: 8, max: 16),
      MuscleGroup.quads: (min: 10, max: 20),
      MuscleGroup.hamstrings: (min: 8, max: 16),
      MuscleGroup.glutes: (min: 8, max: 16),
      MuscleGroup.calves: (min: 8, max: 16),
      MuscleGroup.abs: (min: 6, max: 12),
      MuscleGroup.traps: (min: 6, max: 12),
      MuscleGroup.lats: (min: 10, max: 20),
    };

    final range = optimalRanges[muscle] ?? (min: 8, max: 16);

    if (weeklySets < range.min) {
      return VolumeStatus.undertrained;
    } else if (weeklySets > range.max) {
      return VolumeStatus.overtrained;
    }
    return VolumeStatus.optimal;
  }
}

class VolumeData {
  final int sets;
  final double volume;

  VolumeData({required this.sets, required this.volume});
}

enum VolumeIntensity {
  none,
  low,
  medium,
  high,
  max,
}

enum VolumeStatus {
  undertrained,
  optimal,
  overtrained,
}
