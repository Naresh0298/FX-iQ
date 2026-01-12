import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../core/algorithms/progressive_overload.dart';

/// AI Suggestion Card - Shows during workouts with weight/rep recommendations
class AISuggestionCard extends StatefulWidget {
  final ProgressionSuggestion suggestion;
  final VoidCallback? onApply;
  final VoidCallback? onDismiss;

  const AISuggestionCard({
    super.key,
    required this.suggestion,
    this.onApply,
    this.onDismiss,
  });

  @override
  State<AISuggestionCard> createState() => _AISuggestionCardState();
}

class _AISuggestionCardState extends State<AISuggestionCard> {
  bool _isExplanationExpanded = false;
  late ConfettiController _confettiController;
  
  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 2));
    
    // Trigger celebration if it's a PR (maintain type with weight increase)
    if (widget.suggestion.type == SuggestionType.maintain && 
        widget.suggestion.currentWeight != null &&
        widget.suggestion.context != null &&
        widget.suggestion.context!.contains('Previous Best')) {
      // Delay slightly to ensure widget is built
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _confettiController.play();
        }
      });
    }
  }
  
  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _getSuggestionColor().withOpacity(0.15),
                _getSuggestionColor().withOpacity(0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _getSuggestionColor().withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _getSuggestionColor().withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getSuggestionIcon(),
                  color: _getSuggestionColor(),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'AI Suggestion',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _getSuggestionColor(),
                ),
              ),
              const Spacer(),
              _buildConfidenceBadge(),
            ],
          ),
          const SizedBox(height: 12),
          
          // Main Message
          Text(
            widget.suggestion.message,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          
          // Context (History)
          if (widget.suggestion.context != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.surfaceLight),
              ),
              child: Text(
                widget.suggestion.context!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                   color: AppTheme.textSecondary,
                   fontSize: 11,
                ),
              ),
            ),
          ],
          
          // Weight Suggestion
          if (widget.suggestion.suggestedWeight != null) ...[
            const SizedBox(height: 16),
            _buildWeightSuggestion(context),
          ],
          
          // Alternative suggestion
          if (widget.suggestion.alternativeMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.suggestion.alternativeMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          
          // Explanation section (expandable)
          if (widget.suggestion.explanation != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() => _isExplanationExpanded = !_isExplanationExpanded),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primary.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Why this works',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          _isExplanationExpanded ? Icons.expand_less : Icons.expand_more,
                          color: AppTheme.textMuted,
                        ),
                      ],
                    ),
                    if (_isExplanationExpanded) ...[
                      const SizedBox(height: 8),
                      if (widget.suggestion.progressionPrinciple != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.suggestion.progressionPrinciple!,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        widget.suggestion.explanation!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          
          // Action buttons
          if (widget.onApply != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: widget.onApply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getSuggestionColor(),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Apply Suggestion'),
                  ),
                ),
                if (widget.onDismiss != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close),
                    color: AppTheme.textMuted,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    ),
    // Confetti overlay for PR celebration
    if (widget.suggestion.type == SuggestionType.maintain && 
        widget.suggestion.context != null &&
        widget.suggestion.context!.contains('Previous Best'))
      Positioned(
        top: 0,
        child: ConfettiWidget(
          confettiController: _confettiController,
          blastDirectionality: BlastDirectionality.explosive,
          emissionFrequency: 0.02,
          numberOfParticles: 20,
          gravity: 0.3,
          colors: const [
            AppTheme.primary,
            AppTheme.accent,
            AppTheme.success,
            Colors.yellow,
            Colors.orange,
          ],
        ),
      ),
    ],
    );
  }

  Widget _buildWeightSuggestion(BuildContext context) {
    final hasIncrease = widget.suggestion.suggestedWeight != null && 
        widget.suggestion.currentWeight != null &&
        widget.suggestion.suggestedWeight! > widget.suggestion.currentWeight!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Current weight
          Column(
            children: [
              Text(
                'Current',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.suggestion.currentWeight?.toInt() ?? '--'} kg',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          
          // Arrow
          if (hasIncrease)
            const Icon(
              Icons.arrow_forward,
              color: AppTheme.success,
            ),
          
          // Suggested weight
          Column(
            children: [
              Text(
                'Suggested',
                style: TextStyle(
                  fontSize: 11,
                  color: _getSuggestionColor(),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${widget.suggestion.suggestedWeight?.toInt() ?? '--'} kg',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: _getSuggestionColor(),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (hasIncrease) ...[
                    const SizedBox(width: 4),
                    Text(
                      widget.suggestion.currentWeight! > 0
                          ? '+${((widget.suggestion.suggestedWeight! - widget.suggestion.currentWeight!) / widget.suggestion.currentWeight! * 100).toInt()}%'
                          : '+${widget.suggestion.suggestedWeight!.toInt()} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          
          // Target reps
          if (widget.suggestion.suggestedReps != null)
             _buildStatColumn(
               context, 
               'Target', 
               '${widget.suggestion.suggestedSetCount} x ${widget.suggestion.suggestedReps}', 
               AppTheme.primary
             ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildConfidenceBadge() {
    final confidencePercent = (widget.suggestion.confidence * 100).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.psychology,
            size: 14,
            color: AppTheme.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            '$confidencePercent%',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Color _getSuggestionColor() {
    switch (widget.suggestion.type) {
      case SuggestionType.increaseWeight:
        return AppTheme.success;
      case SuggestionType.increaseReps:
        return AppTheme.primary;
      case SuggestionType.deload:
        return AppTheme.warning;
      case SuggestionType.maintain:
      case SuggestionType.maintainAndPush:
        return AppTheme.accent;
      case SuggestionType.newExercise:
      case SuggestionType.buildBaseline:
        return AppTheme.primary;
    }
  }

  IconData _getSuggestionIcon() {
    switch (widget.suggestion.type) {
      case SuggestionType.increaseWeight:
        return Icons.trending_up;
      case SuggestionType.increaseReps:
        return Icons.add;
      case SuggestionType.deload:
        return Icons.trending_down;
      case SuggestionType.maintain:
      case SuggestionType.maintainAndPush:
        return Icons.trending_flat;
      case SuggestionType.newExercise:
        return Icons.fiber_new;
      case SuggestionType.buildBaseline:
        return Icons.foundation;
    }
  }
}

/// Compact version for inline display
class AISuggestionChip extends StatelessWidget {
  final ProgressionSuggestion suggestion;
  final VoidCallback? onTap;

  const AISuggestionChip({
    super.key,
    required this.suggestion,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _getColor().withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _getColor().withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 14, color: _getColor()),
            const SizedBox(width: 6),
            Text(
              _getShortMessage(),
              style: TextStyle(
                fontSize: 12,
                color: _getColor(),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getColor() {
    switch (suggestion.type) {
      case SuggestionType.increaseWeight:
        return AppTheme.success;
      case SuggestionType.deload:
        return AppTheme.warning;
      default:
        return AppTheme.primary;
    }
  }

  String _getShortMessage() {
    if (suggestion.suggestedWeight != null && suggestion.currentWeight != null) {
      if (suggestion.suggestedWeight! > suggestion.currentWeight!) {
        return 'Try ${suggestion.suggestedWeight!.toInt()} kg';
      }
    }
    return 'AI Tip Available';
  }
}
