import '../database/database_helper.dart';
import '../models/models.dart';

/// Progressive Overload Engine - AI-Powered Suggestions
/// 
/// Implements intelligent logic for suggesting optimal weight, reps, and sets
/// based on the user's performance history and goals.
/// 
/// Core Principles:
/// 1. Double Progression: Increase reps first, then weight
/// 2. Volume Load Tracking: Track total volume (weight × reps × sets)
/// 3. Fatigue Management: Monitor RPE trends to prevent overtraining
/// 4. Plateau Detection: Identify stalls and suggest variations
class ProgressiveOverloadEngine {
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Analyzes an exercise's history and suggests optimal next set parameters
  /// 
  /// Returns a comprehensive [ProgressionSuggestion] with:
  /// - Recommended weight for next set
  /// - Target rep range
  /// - Alternative approaches if plateaued
  /// - Suggested reps and sets tailored to the goal
  Future<ProgressionSuggestion> analyzeExercise({
    required String exerciseId,
    PhysiqueGoal goal = PhysiqueGoal.muscleGain, // Default to hypertrophy
    int? targetReps, // Optional override
    List<ExerciseSet>? currentSets,
    int? currentSetNumber,
  }) async {
    // 1. Fetch History (including creating baseline if needed)
    final history = await _db.getExerciseHistory(exerciseId);
    
    // Determine optimal rep range based on goal if not overridden
    final int effectiveTargetReps = targetReps ?? _getTargetRepsForGoal(goal);

    // Convert current sets to history format and append
    final currentHistory = (currentSets ?? []).map((s) {
      final map = s.toMap();
      map['date'] = DateTime.now().toIso8601String(); // Use today's date
      return map;
    }).toList();
    
    // Combine: history (old) + current (now)
    // Note: getExerciseHistory returns maps.
    final fullHistory = [...currentHistory, ...history];
    
    if (fullHistory.isEmpty) {
      // Suggest starting weight based on equipment type (needs exercise object)
      return ProgressionSuggestion(
        type: SuggestionType.newExercise,
        message: '🆕 New exercise! Start light and focus on form.',
        suggestedReps: effectiveTargetReps,
        suggestedWeight: 0, // Will be updated with equipment-specific logic
        confidence: 0.5,
        explanation: 'Starting with manageable weight allows you to master technique before adding load.',
        progressionPrinciple: 'Form First',
      );
    }

    // Group sets by session date
    final sessions = _groupBySession(fullHistory);
    
    if (sessions.length < 2) {
      final lastWeight = _getMaxWeight(sessions[0]);
      final suggestedWeight = lastWeight > 0 ? lastWeight : 10.0; // Default 10kg if no weight
      return ProgressionSuggestion(
        type: SuggestionType.buildBaseline,
        message: 'Building baseline. Match or beat your last session!',
        currentWeight: lastWeight,
        suggestedWeight: suggestedWeight,
        suggestedReps: effectiveTargetReps,
        confidence: 0.6,
        explanation: 'Consistency is key. Repeat this performance to establish your working weight.',
        progressionPrinciple: 'Baseline Building',
      );
    }

    // 3. Analyze Progression Pattern
    final analysis = _analyzeProgressionPattern(
      sessions, 
      effectiveTargetReps,
    );

    // 4. Generate Suggestion
    return _generateSuggestion(
      analysis: analysis,
      targetReps: effectiveTargetReps,
      weightIncrement: 2.5, // Standard smallest plate jump
    );
  }

  int _getTargetRepsForGoal(PhysiqueGoal goal, {double? avgRepsLast}) {
    // Base target from goal - varies by training style
    switch (goal) {
      case PhysiqueGoal.strength:
        return 5; // Heavy weight, low reps
      case PhysiqueGoal.muscleGain:
      case PhysiqueGoal.bodybuilding:
      case PhysiqueGoal.classicPhysique:
        return 10; // Hypertrophy sweet spot
      case PhysiqueGoal.mensPhysique:
        return 12; // More volume for aesthetics
      case PhysiqueGoal.fatLoss:
      case PhysiqueGoal.wellness:
      case PhysiqueGoal.generalFitness:
        return 15; // High reps for metabolic stress
    }
  }

  /// Analyze the user's full workout week and provide strategic insights
  Future<List<WorkoutInsight>> analyzeWeeklyProgress(List<Workout> workouts) async {
    final insights = <WorkoutInsight>[];
    
    if (workouts.isEmpty) {
      insights.add(WorkoutInsight(
        type: InsightType.getStarted,
        title: 'Ready to begin!',
        message: 'Start your first workout to get personalized recommendations.',
        icon: '🚀',
      ));
      return insights;
    }

    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));
    
    // This week's workouts
    final thisWeek = workouts.where((w) => 
      w.date.isAfter(weekStart) || w.date.isAtSameMomentAs(weekStart)
    ).toList();
    
    // Last week's workouts
    final lastWeek = workouts.where((w) => 
      w.date.isAfter(lastWeekStart) && w.date.isBefore(weekStart)
    ).toList();
    
    // Volume comparison
    final thisWeekVolume = _calculateTotalVolume(thisWeek);
    final lastWeekVolume = _calculateTotalVolume(lastWeek);
    
    if (lastWeekVolume > 0 && thisWeekVolume > 0) {
      final volumeChange = ((thisWeekVolume - lastWeekVolume) / lastWeekVolume) * 100;
      
      if (volumeChange >= 5) {
        insights.add(WorkoutInsight(
          type: InsightType.volumeUp,
          title: 'Volume Up ${volumeChange.toInt()}%! 📈',
          message: 'Great progress! You\'re putting in more work than last week.',
          icon: '🔥',
          value: volumeChange,
        ));
      } else if (volumeChange <= -10) {
        insights.add(WorkoutInsight(
          type: InsightType.volumeDown,
          title: 'Volume Down ${volumeChange.abs().toInt()}%',
          message: 'Training volume dropped. Consider adding sets or exercises.',
          icon: '⚠️',
          value: volumeChange,
        ));
      }
    }

    // Find exercises ready for progression
    final readyToProgress = await _findExercisesReadyForProgression(workouts);
    if (readyToProgress.isNotEmpty) {
      insights.add(WorkoutInsight(
        type: InsightType.readyToProgress,
        title: '${readyToProgress.length} exercises ready to progress!',
        message: 'You\'ve hit your targets. Time to add weight on: ${readyToProgress.take(3).join(", ")}',
        icon: '💪',
        exercises: readyToProgress,
      ));
    }

    // Check muscle balance
    final muscleVolumes = _calculateMuscleVolumes(thisWeek);
    final imbalances = _detectMuscleImbalances(muscleVolumes);
    if (imbalances.isNotEmpty) {
      insights.add(WorkoutInsight(
        type: InsightType.muscleImbalance,
        title: 'Muscle Balance Check',
        message: 'Consider adding more work for: ${imbalances.join(", ")}',
        icon: '⚖️',
        muscles: imbalances,
      ));
    }

    // RPE check - are they pushing too hard?
    final avgRpe = _calculateAverageRpe(thisWeek);
    if (avgRpe != null && avgRpe > 9.0) {
      insights.add(WorkoutInsight(
        type: InsightType.highFatigue,
        title: 'High Training Intensity',
        message: 'Average RPE is ${avgRpe.toStringAsFixed(1)}. Consider a deload week soon.',
        icon: '😤',
        value: avgRpe,
      ));
    }

    // If no insights, give encouragement
    if (insights.isEmpty) {
      insights.add(WorkoutInsight(
        type: InsightType.onTrack,
        title: 'You\'re on track! 🎯',
        message: 'Keep up the consistent training. Progress takes time!',
        icon: '✨',
      ));
    }

    return insights;
  }

  /// Get AI suggestion for the next workout
  Future<NextWorkoutSuggestion> suggestNextWorkout({
    required List<Workout> recentWorkouts,
    required UserProfile? userProfile,
  }) async {
    if (recentWorkouts.isEmpty) {
      return NextWorkoutSuggestion(
        splitName: 'Full Body',
        focusMuscles: [MuscleGroup.chest, MuscleGroup.back, MuscleGroup.quads],
        reason: 'Start with a balanced full body workout to build your foundation.',
      );
    }

    // Analyze which muscles were trained recently
    final muscleRecency = _analyzeMuscleRecency(recentWorkouts);
    
    // Find muscles that haven't been trained in 3+ days
    final needsWork = muscleRecency.entries
        .where((e) => e.value >= 3)
        .map((e) => e.key)
        .toList();

    if (needsWork.isEmpty) {
      return NextWorkoutSuggestion(
        splitName: 'Rest Day',
        focusMuscles: [],
        reason: 'All muscle groups trained recently. Consider active recovery.',
      );
    }

    // Suggest based on what needs work
    if (needsWork.contains(MuscleGroup.chest) && needsWork.contains(MuscleGroup.triceps)) {
      return NextWorkoutSuggestion(
        splitName: 'Push Day',
        focusMuscles: [MuscleGroup.chest, MuscleGroup.frontDelts, MuscleGroup.triceps],
        reason: 'Your pushing muscles are recovered and ready to train.',
      );
    } else if (needsWork.contains(MuscleGroup.back) && needsWork.contains(MuscleGroup.biceps)) {
      return NextWorkoutSuggestion(
        splitName: 'Pull Day',
        focusMuscles: [MuscleGroup.back, MuscleGroup.lats, MuscleGroup.biceps],
        reason: 'Your pulling muscles have had adequate rest.',
      );
    } else if (needsWork.contains(MuscleGroup.quads) || needsWork.contains(MuscleGroup.hamstrings)) {
      return NextWorkoutSuggestion(
        splitName: 'Leg Day',
        focusMuscles: [MuscleGroup.quads, MuscleGroup.hamstrings, MuscleGroup.glutes],
        reason: 'Time to train legs! They\'ve had enough recovery.',
      );
    }

    return NextWorkoutSuggestion(
      splitName: 'Upper Body',
      focusMuscles: needsWork.take(4).toList(),
      reason: 'Balanced upper body session based on your recovery.',
    );
  }

  // ============ Private Helper Methods ============

  /// Groups sets by workout date
  List<List<Map<String, dynamic>>> _groupBySession(List<Map<String, dynamic>> history) {
    Map<String, List<Map<String, dynamic>>> grouped = {};
    
    for (final set in history) {
      final date = set['date'] as String;
      grouped.putIfAbsent(date, () => []);
      grouped[date]!.add(set);
    }

    final sortedDates = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedDates.map((date) => grouped[date]!).toList();
  }

  /// Analyze progression pattern across sessions
  _ProgressionAnalysis _analyzeProgressionPattern(
    List<List<Map<String, dynamic>>> sessions,
    int targetReps,
  ) {
    final lastSession = sessions[0];
    final previousSession = sessions[1];

    final lastWeight = _getMaxWeight(lastSession);
    final previousWeight = _getMaxWeight(previousSession);
    final lastHitTarget = _sessionHitTarget(lastSession, targetReps);
    final previousHitTarget = _sessionHitTarget(previousSession, targetReps);
    final lastAvgRpe = _getAverageRpe(lastSession) ?? 8.0;
    final lastAvgReps = _getAverageReps(lastSession);
    final trend = lastWeight > previousWeight ? 'up' : (lastWeight < previousWeight ? 'down' : 'stable');

    return _ProgressionAnalysis(
      currentWeight: lastWeight,
      previousWeight: previousWeight,
      hitTargetLast: lastHitTarget,
      hitTargetPrevious: previousHitTarget,
      averageRpe: lastAvgRpe,
      avgRepsLast: lastAvgReps,
      trend: trend,
      sessionsAnalyzed: sessions.length,
    );
  }

  /// Generate the final suggestion based on analysis
  ProgressionSuggestion _generateSuggestion({
    required _ProgressionAnalysis analysis,
    required int targetReps,
    required double weightIncrement,
  }) {
    // CASE 0: Bodyweight Mastery (0kg -> Weighted)
    if (analysis.currentWeight == 0 && analysis.avgRepsLast >= (targetReps + 2)) {
      return ProgressionSuggestion(
        type: SuggestionType.increaseWeight,
        message: '🦍 Bodyweight mastered! Time for Weighted Calisthenics.',
        context: 'You crushed ${analysis.avgRepsLast.toInt()} reps!',
        currentWeight: 0,
        suggestedWeight: 2.5,
        suggestedReps: targetReps,
        suggestedSetCount: 3,
        alternativeMessage: 'Hold a 2.5kg plate or dumbbell',
        confidence: 0.95,
        explanation: 'After mastering high reps with bodyweight, adding external load maintains progressive overload and continues building strength.',
        progressionPrinciple: 'Progressive Overload',
      );
    }

    // CASE 0.5: Already increased weight this session (PR) -> Lock it in
    if (analysis.currentWeight > analysis.previousWeight + 1.0 && analysis.hitTargetLast) {
       return ProgressionSuggestion(
          type: SuggestionType.maintain,
          message: '🚀 New PR (${analysis.currentWeight.toInt()}kg) unlocked! Lock it in.',
          context: 'Previous Best: ${analysis.previousWeight.toInt()}kg',
          currentWeight: analysis.currentWeight,
          suggestedWeight: analysis.currentWeight,
          suggestedReps: targetReps,
          suggestedSetCount: 3,
          confidence: 0.95,
          explanation: 'You just set a new personal record! Repeat this weight for 1-2 sessions to solidify the gain before adding more.',
          progressionPrinciple: 'PR Consolidation',
       );
    }

    // CASE 1: Hit target 2 sessions in a row → Offer choice: INCREASE WEIGHT or REPS
    if (analysis.hitTargetLast && analysis.hitTargetPrevious) {
      final increase = analysis.currentWeight * (weightIncrement / 100);
      double suggestedWeight = _roundToNearest(analysis.currentWeight + increase, 2.5);
      
      if (suggestedWeight <= analysis.currentWeight) {
        suggestedWeight = analysis.currentWeight + 2.5;
      }

      // Variable rep progression based on how well they're performing
      int repIncrease;
      if (analysis.avgRepsLast >= targetReps + 2) {
        // Crushing it! Suggest bigger rep jump
        repIncrease = 5; // e.g., 10 → 15
      } else if (analysis.avgRepsLast >= targetReps + 1) {
        // Solid performance
        repIncrease = 4; // e.g., 10 → 14
      } else {
        // Just hitting target
        repIncrease = 2; // e.g., 10 → 12
      }
      
      final repAlternative = targetReps + repIncrease;

      return ProgressionSuggestion(
        type: SuggestionType.increaseWeight,
        message: '🔥 Progressive overload time! You hit $targetReps reps twice.',
        context: 'Recent Best: ${analysis.currentWeight.toInt()}kg for $targetReps reps',
        currentWeight: analysis.currentWeight,
        suggestedWeight: suggestedWeight,
        suggestedReps: targetReps,
        suggestedSetCount: 3,
        alternativeMessage: 'OR increase reps: ${analysis.currentWeight.toInt()}kg x $repAlternative-${repAlternative + 2} reps',
        confidence: 0.9,
        explanation: 'You can progress by adding weight OR increasing reps. Both build strength - weight is faster strength gains, reps build more volume.',
        progressionPrinciple: 'Double Progression',
      );
    }

    // CASE 2: Exceeded target reps → Build reps at current weight before adding more
    // This implements wave progression: 11kg x 8 → 11kg x 10 → 11kg x 12 → 12kg x 8
    // MUST come before regular "hit target" case to catch when user beats target
    if (analysis.hitTargetLast && analysis.avgRepsLast > targetReps) {
      // User beat the target, suggest pushing reps even higher at same weight
      final currentReps = analysis.avgRepsLast.toInt();
      final nextRepTarget = currentReps + 2; // e.g., 10 → 12
      
      return ProgressionSuggestion(
        type: SuggestionType.increaseReps,
        message: '📈 You crushed $targetReps! Let\'s build more reps at ${analysis.currentWeight.toInt()}kg.',
        context: 'Last: ${analysis.currentWeight.toInt()}kg x $currentReps reps',
        currentWeight: analysis.currentWeight,
        suggestedWeight: analysis.currentWeight, // Same weight
        suggestedReps: nextRepTarget, // More reps
        suggestedSetCount: 3,
        alternativeMessage: 'Hit $nextRepTarget-${nextRepTarget + 2} reps to earn weight increase',
        confidence: 0.85,
        explanation: 'Building reps at this weight increases your work capacity. Once you hit ${nextRepTarget + 2}+ reps, you\'ll be ready for heavier weight with confidence!',
        progressionPrinciple: 'Wave Progression (Reps First)',
      );
    }

    // CASE 3: Hit target last session but not previous → Keep pushing
    if (analysis.hitTargetLast && !analysis.hitTargetPrevious) {
      return ProgressionSuggestion(
        type: SuggestionType.maintainAndPush,
        message: '💪 Great job hitting your reps! One more session like this.',
        context: 'Recent Best: ${analysis.currentWeight.toInt()}kg x $targetReps reps',
        currentWeight: analysis.currentWeight,
        suggestedWeight: analysis.currentWeight,
        suggestedReps: targetReps,
        suggestedSetCount: 3,
        alternativeMessage: 'Hit $targetReps reps again to unlock weight increase',
        confidence: 0.8,
        explanation: 'Consistency builds strength. One more solid session proves you\'re ready for more weight.',
        progressionPrinciple: 'Consistency & Validation',
      );
    }
    
    // CASE 4: Missed target reps significantly (Failure)
    if (!analysis.hitTargetLast && analysis.avgRepsLast > 0 && analysis.avgRepsLast < (targetReps - 1)) {
        final reducedWeight = _roundToNearest(analysis.currentWeight * 0.85, 2.5); // 15% reduction
        
        // Variable rep increase based on how much they missed
        int repIncrease;
        if (analysis.avgRepsLast < (targetReps - 3)) {
          // Missed by a lot (e.g., 4-5 reps below)
          repIncrease = 5; // Big rep boost for confidence
        } else if (analysis.avgRepsLast < (targetReps - 2)) {
          // Missed moderately
          repIncrease = 4;
        } else {
          // Just barely missed
          repIncrease = 3;
        }
        
        final deloadReps = targetReps + repIncrease;
        
        return ProgressionSuggestion(
          type: SuggestionType.deload,
          message: '💪 Let\'s build back up! Drop weight, increase reps.',
          context: 'Last: ${analysis.currentWeight.toInt()}kg x ${analysis.avgRepsLast.toStringAsFixed(1)} avg reps',
          currentWeight: analysis.currentWeight,
          suggestedWeight: reducedWeight,
          suggestedReps: deloadReps,
          suggestedSetCount: 3,
          alternativeMessage: 'Try ${reducedWeight.toInt()}kg x $deloadReps-${deloadReps + 2} reps',
          confidence: 0.85,
          explanation: 'Reducing weight by 15% and increasing reps lets you maintain volume while perfecting form. You\'ll feel strong hitting those reps!',
          progressionPrinciple: 'Strategic Deload + Volume',
        );
    }

    // CASE 4: High RPE (struggling) → Consider deload with higher reps
    if (analysis.averageRpe >= 9.5) {
      final deloadWeight = _roundToNearest(analysis.currentWeight * 0.85, 2.5); // 15% reduction
      final deloadReps = targetReps + 2; // Slightly more reps
      return ProgressionSuggestion(
        type: SuggestionType.deload,
        message: '😤 RPE very high. Time for active recovery.',
        context: 'Last RPE: ${analysis.averageRpe.toStringAsFixed(1)}',
        currentWeight: analysis.currentWeight,
        suggestedWeight: deloadWeight,
        suggestedReps: deloadReps,
        suggestedSetCount: 3,
        alternativeMessage: 'Deload to ${deloadWeight.toInt()}kg x $deloadReps reps for recovery',
        confidence: 0.85,
        explanation: 'High RPE means you\'re pushing too hard. A strategic deload with more reps at lower weight lets your body recover while maintaining volume.',
        progressionPrinciple: 'Fatigue Management',
      );
    }

    // CASE 5: Default - maintain and keep working
    return ProgressionSuggestion(
      type: SuggestionType.maintain,
      message: '🎯 Keep pushing for $targetReps reps. You\'re getting closer!',
      context: 'Current Load: ${analysis.currentWeight.toInt()}kg',
      currentWeight: analysis.currentWeight,
      suggestedWeight: analysis.currentWeight,
      suggestedReps: targetReps,
      suggestedSetCount: 3,
      confidence: 0.7,
      explanation: 'Struggle is part of the process. Keep working at this weight to build the capacity for progression.',
      progressionPrinciple: 'Volume Accumulation',
    );
  }

  double _getAverageReps(List<Map<String, dynamic>> session) {
    final reps = session.where((s) => s['reps'] != null).map((s) => (s['reps'] as num).toDouble()).toList();
    if (reps.isEmpty) return 0.0;
    return reps.reduce((a, b) => a + b) / reps.length;
  }

  bool _sessionHitTarget(List<Map<String, dynamic>> session, int targetReps) {
    if (session.isEmpty) return false;
    final workingSets = session.where((s) => s['reps'] != null).toList();
    final setsHittingTarget = workingSets.where((s) => (s['reps'] as int) >= targetReps).length;
    return setsHittingTarget >= (workingSets.length * 0.75);
  }

  double _getMaxWeight(List<Map<String, dynamic>> session) {
    if (session.isEmpty) return 0;
    return session.map((s) => (s['weight'] as num).toDouble()).reduce((a, b) => a > b ? a : b);
  }

  double? _getAverageRpe(List<Map<String, dynamic>> session) {
    final rpes = session.where((s) => s['rpe'] != null).map((s) => (s['rpe'] as num).toDouble()).toList();
    if (rpes.isEmpty) return null;
    return rpes.reduce((a, b) => a + b) / rpes.length;
  }

  double _roundToNearest(double value, double increment) {
    return (value / increment).round() * increment;
  }

  double _calculateTotalVolume(List<Workout> workouts) {
    double total = 0;
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        for (final set in exercise.sets) {
          if (!set.isWarmup && !set.isBodyWeight) {
            total += set.weight * set.reps;
          }
        }
      }
    }
    return total;
  }

  Map<MuscleGroup, int> _analyzeMuscleRecency(List<Workout> workouts) {
    final recency = <MuscleGroup, int>{};
    final now = DateTime.now();
    
    for (final muscle in MuscleGroup.values) {
      recency[muscle] = 7; // Default: assume not trained in 7 days
    }
    
    for (final workout in workouts) {
      final daysDiff = now.difference(workout.date).inDays;
      for (final exercise in workout.exercises) {
        final muscle = exercise.exercise.primaryMuscle;
        if (daysDiff < (recency[muscle] ?? 7)) {
          recency[muscle] = daysDiff;
        }
      }
    }
    
    return recency;
  }

  Future<List<String>> _findExercisesReadyForProgression(List<Workout> workouts) async {
    final readyExercises = <String>[];
    final exerciseIds = <String>{};
    
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        exerciseIds.add(exercise.exercise.id);
      }
    }
    
    for (final exerciseId in exerciseIds.take(10)) {
      // Use hypertrophy rep range as default for weekly insights
      final suggestion = await analyzeExercise(
        exerciseId: exerciseId, 
        goal: PhysiqueGoal.muscleGain,
      );
      if (suggestion.type == SuggestionType.increaseWeight) {
        final exercise = workouts.expand((w) => w.exercises)
            .firstWhere((e) => e.exercise.id == exerciseId, orElse: () => workouts.first.exercises.first);
        readyExercises.add(exercise.exercise.name);
      }
    }
    
    return readyExercises;
  }

  Map<MuscleGroup, double> _calculateMuscleVolumes(List<Workout> workouts) {
    final volumes = <MuscleGroup, double>{};
    
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        final muscle = exercise.exercise.primaryMuscle;
        double exerciseVolume = 0;
        for (final set in exercise.sets) {
          if (!set.isWarmup) {
            final weight = set.isBodyWeight ? 50 : set.weight;
            exerciseVolume += weight * set.reps;
          }
        }
        volumes[muscle] = (volumes[muscle] ?? 0) + exerciseVolume;
      }
    }
    
    return volumes;
  }

  List<String> _detectMuscleImbalances(Map<MuscleGroup, double> volumes) {
    if (volumes.isEmpty) return [];
    
    final avgVolume = volumes.values.reduce((a, b) => a + b) / volumes.length;
    final imbalances = <String>[];
    
    // Key muscles that should have balanced volume
    final keyMuscles = [
      MuscleGroup.back, MuscleGroup.chest,
      MuscleGroup.quads, MuscleGroup.hamstrings,
      MuscleGroup.frontDelts, MuscleGroup.rearDelts,
    ];
    
    for (final muscle in keyMuscles) {
      final volume = volumes[muscle] ?? 0;
      if (volume < avgVolume * 0.5) {
        imbalances.add(muscle.displayName);
      }
    }
    
    return imbalances;
  }

  double? _calculateAverageRpe(List<Workout> workouts) {
    final allRpes = <double>[];
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        for (final set in exercise.sets) {
          if (set.rpe != null && !set.isWarmup) {
            allRpes.add(set.rpe!.toDouble());
          }
        }
      }
    }
    if (allRpes.isEmpty) return null;
    return allRpes.reduce((a, b) => a + b) / allRpes.length;
  }
}

// ============ Data Classes ============

class _ProgressionAnalysis {
  final double currentWeight;
  final double previousWeight;
  final bool hitTargetLast;
  final bool hitTargetPrevious;
  final double averageRpe;
  final double avgRepsLast;
  final String trend;
  final int sessionsAnalyzed;

  _ProgressionAnalysis({
    required this.currentWeight,
    required this.previousWeight,
    required this.hitTargetLast,
    required this.hitTargetPrevious,
    required this.averageRpe,
    required this.avgRepsLast,
    required this.trend,
    required this.sessionsAnalyzed,
  });
}

enum SuggestionType {
  increaseWeight,
  increaseReps,
  maintain,
  maintainAndPush,
  deload,
  newExercise,
  buildBaseline,
}

class ProgressionSuggestion {
  final SuggestionType type;
  final String message;
  final String? context;
  final double? currentWeight;
  final double? suggestedWeight;
  final int? suggestedReps;
  final int suggestedSetCount;
  final String? alternativeMessage;
  final double confidence; // 0.0 to 1.0
  final String? explanation; // WHY this suggestion works
  final String? progressionPrinciple; // The training principle being applied

  ProgressionSuggestion({
    required this.type,
    required this.message,
    this.context,
    this.currentWeight,
    this.suggestedWeight,
    this.suggestedReps,
    this.suggestedSetCount = 3,
    this.alternativeMessage,
    this.confidence = 0.7,
    this.explanation,
    this.progressionPrinciple,
  });
}

enum InsightType {
  volumeUp,
  volumeDown,
  readyToProgress,
  muscleImbalance,
  highFatigue,
  onTrack,
  getStarted,
}

class WorkoutInsight {
  final InsightType type;
  final String title;
  final String message;
  final String icon;
  final double? value;
  final List<String>? exercises;
  final List<String>? muscles;

  WorkoutInsight({
    required this.type,
    required this.title,
    required this.message,
    required this.icon,
    this.value,
    this.exercises,
    this.muscles,
  });
}

class NextWorkoutSuggestion {
  final String splitName;
  final List<MuscleGroup> focusMuscles;
  final String reason;

  NextWorkoutSuggestion({
    required this.splitName,
    required this.focusMuscles,
    required this.reason,
  });
}
