import '../models/models.dart';

/// 3D Shoulders Logic - Priority Programming for Men's Physique
/// 
/// Ensures lateral deltoid exercises are scheduled optimally
/// for achieving the iconic "3D shoulders" look.
class ShoulderPriorityEngine {
  
  /// Minimum lateral delt sessions per week for 3D look
  static const int minLateralDeltDays = 3;
  
  /// Resistance curve rotation for variety and complete development
  static const List<ResistanceCurve> resistanceRotation = [
    ResistanceCurve.flat,      // Machines (constant tension)
    ResistanceCurve.descending, // Dumbbells (peak at bottom)
    ResistanceCurve.bell,      // Cables (peak in middle)
  ];

  /// Check if user should add lateral delt work today
  static bool shouldIncludeLateralDelts({
    required PhysiqueGoal goal,
    required List<MuscleGroup> focusAreas,
    required int lateralDeltSessionsThisWeek,
    required int currentDayOfWeek, // 1 = Monday, 7 = Sunday
  }) {
    // Always include for Men's Physique focus
    if (goal == PhysiqueGoal.mensPhysique) {
      return lateralDeltSessionsThisWeek < minLateralDeltDays;
    }

    // Include if user has lateral delts as focus area
    if (focusAreas.contains(MuscleGroup.lateralDelts)) {
      return lateralDeltSessionsThisWeek < minLateralDeltDays;
    }

    return false;
  }

  /// Get recommended resistance curve for today's lateral delt work
  static ResistanceCurve getRecommendedResistanceCurve(int sessionNumber) {
    return resistanceRotation[sessionNumber % resistanceRotation.length];
  }

  /// Reorder exercises to put focus muscles first (when energy is highest)
  static List<Exercise> prioritizeExercises({
    required List<Exercise> exercises,
    required List<MuscleGroup> focusAreas,
    required PhysiqueGoal goal,
  }) {
    // Define priority muscles based on goal
    List<MuscleGroup> priorityMuscles = [...focusAreas];
    
    // Add goal-specific priorities
    switch (goal) {
      case PhysiqueGoal.mensPhysique:
        // V-taper: lateral delts, lats, upper chest
        priorityMuscles.addAll([
          MuscleGroup.lateralDelts,
          MuscleGroup.lats,
          MuscleGroup.chest,
        ]);
        break;
      case PhysiqueGoal.classicPhysique:
        // Balanced but emphasize shoulders and back
        priorityMuscles.addAll([
          MuscleGroup.lateralDelts,
          MuscleGroup.back,
          MuscleGroup.chest,
        ]);
        break;
      case PhysiqueGoal.bodybuilding:
        // All major muscle groups equal priority
        break;
      case PhysiqueGoal.wellness:
        // Lower body focus
        priorityMuscles.addAll([
          MuscleGroup.glutes,
          MuscleGroup.hamstrings,
          MuscleGroup.quads,
        ]);
        break;
    }

    // Remove duplicates
    priorityMuscles = priorityMuscles.toSet().toList();

    // Sort exercises: priority muscles first
    final sorted = List<Exercise>.from(exercises);
    sorted.sort((a, b) {
      final aPriority = priorityMuscles.indexOf(a.primaryMuscle);
      final bPriority = priorityMuscles.indexOf(b.primaryMuscle);
      
      // -1 means not in priority list, put at end
      if (aPriority == -1 && bPriority == -1) return 0;
      if (aPriority == -1) return 1;
      if (bPriority == -1) return -1;
      
      return aPriority.compareTo(bPriority);
    });

    return sorted;
  }

  /// Generate lateral delt exercise recommendations
  static List<LateralDeltRecommendation> getWeeklyLateralDeltPlan() {
    return [
      LateralDeltRecommendation(
        day: 1, // Monday
        exerciseName: 'Cable Lateral Raise',
        sets: 4,
        repRange: '12-15',
        resistanceCurve: ResistanceCurve.bell,
        notes: 'Constant tension throughout range',
      ),
      LateralDeltRecommendation(
        day: 3, // Wednesday
        exerciseName: 'Dumbbell Lateral Raise',
        sets: 4,
        repRange: '10-12',
        resistanceCurve: ResistanceCurve.descending,
        notes: 'Control the negative, pause at top',
      ),
      LateralDeltRecommendation(
        day: 5, // Friday
        exerciseName: 'Machine Lateral Raise',
        sets: 3,
        repRange: '15-20',
        resistanceCurve: ResistanceCurve.flat,
        notes: 'High reps for pump, drop sets allowed',
      ),
    ];
  }
}

class LateralDeltRecommendation {
  final int day;
  final String exerciseName;
  final int sets;
  final String repRange;
  final ResistanceCurve resistanceCurve;
  final String notes;

  LateralDeltRecommendation({
    required this.day,
    required this.exerciseName,
    required this.sets,
    required this.repRange,
    required this.resistanceCurve,
    required this.notes,
  });
}
