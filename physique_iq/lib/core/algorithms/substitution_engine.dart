import '../models/models.dart';
import '../database/database_helper.dart';

/// Exercise Substitution Engine
/// 
/// Suggests alternative exercises targeting the same muscle group
/// while varying equipment and resistance curves for balanced development.
class SubstitutionEngine {
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Find substitute exercises for a given exercise
  Future<List<ExerciseSubstitution>> findSubstitutes(Exercise exercise, {int limit = 5}) async {
    final allExercises = await _db.getExercisesByMuscle(exercise.primaryMuscle);
    
    // Filter out the current exercise
    final candidates = allExercises.where((e) => e.id != exercise.id).toList();
    
    // Score each candidate
    List<ExerciseSubstitution> scored = [];
    
    for (final candidate in candidates) {
      final score = _calculateSubstitutionScore(exercise, candidate);
      final reasoning = _generateReasoning(exercise, candidate);
      
      scored.add(ExerciseSubstitution(
        exercise: candidate,
        score: score,
        reasoning: reasoning,
      ));
    }

    // Sort by score descending
    scored.sort((a, b) => b.score.compareTo(a.score));

    return scored.take(limit).toList();
  }

  /// Calculate how good a substitution is (0-100)
  double _calculateSubstitutionScore(Exercise original, Exercise substitute) {
    double score = 60.0; // Base score for same primary muscle

    // Bonus for different equipment (variety)
    if (substitute.equipment != original.equipment) {
      score += 15;
    }

    // Bonus for different resistance curve
    if (substitute.resistanceCurve != original.resistanceCurve) {
      score += 20;
    }

    // Small bonus for matching secondary muscles
    final matchingSecondary = original.secondaryMuscles
        .where((m) => substitute.secondaryMuscles.contains(m))
        .length;
    score += matchingSecondary * 3;

    return score.clamp(0, 100);
  }

  String _generateReasoning(Exercise original, Exercise substitute) {
    List<String> reasons = [];

    if (substitute.equipment != original.equipment) {
      reasons.add('Uses ${substitute.equipment.name} instead of ${original.equipment.name}');
    }

    if (substitute.resistanceCurve != original.resistanceCurve) {
      reasons.add(_getResistanceCurveExplanation(substitute.resistanceCurve));
    }

    if (reasons.isEmpty) {
      reasons.add('Similar movement pattern');
    }

    return reasons.join('. ');
  }

  String _getResistanceCurveExplanation(ResistanceCurve curve) {
    switch (curve) {
      case ResistanceCurve.ascending:
        return 'Harder at the top (peak contraction)';
      case ResistanceCurve.descending:
        return 'Harder at the bottom (stretched position)';
      case ResistanceCurve.bell:
        return 'Peak tension in the middle';
      case ResistanceCurve.flat:
        return 'Consistent resistance throughout';
    }
  }

  /// Get exercises grouped by resistance curve for balanced training
  Future<Map<ResistanceCurve, List<Exercise>>> getExercisesByCurve(MuscleGroup muscle) async {
    final exercises = await _db.getExercisesByMuscle(muscle);
    
    Map<ResistanceCurve, List<Exercise>> grouped = {};
    for (final curve in ResistanceCurve.values) {
      grouped[curve] = exercises.where((e) => e.resistanceCurve == curve).toList();
    }
    
    return grouped;
  }
}

class ExerciseSubstitution {
  final Exercise exercise;
  final double score;
  final String reasoning;

  ExerciseSubstitution({
    required this.exercise,
    required this.score,
    required this.reasoning,
  });
}
