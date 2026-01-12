import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/algorithms/progressive_overload.dart';
import '../../../core/models/models.dart';
import '../../../core/services/gemini_service.dart';
import '../../workout/providers/workout_provider.dart';

/// AI Insights Card - Shows weekly AI-powered training recommendations
class AIInsightsCard extends StatefulWidget {
  final List<Workout> workouts;
  final bool isLoadingWorkouts;
  
  const AIInsightsCard({
    super.key,
    required this.workouts,
    this.isLoadingWorkouts = false,
  });

  @override
  State<AIInsightsCard> createState() => _AIInsightsCardState();
}

class _AIInsightsCardState extends State<AIInsightsCard> {
  List<WorkoutInsight> _insights = [];
  bool _isLoading = true;
  final _engine = ProgressiveOverloadEngine();

  @override
  void initState() {
    super.initState();
    if (!widget.isLoadingWorkouts) {
      _loadInsights();
    }
  }

  @override
  void didUpdateWidget(AIInsightsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If loading finished, or workouts changed while not loading
    if ((oldWidget.isLoadingWorkouts && !widget.isLoadingWorkouts) ||
        (!widget.isLoadingWorkouts && oldWidget.workouts != widget.workouts)) {
      _loadInsights();
    }
  }

  Future<void> _loadInsights() async {
    // Only analyze if workouts exist to avoid flashing empty state unnecessarily
    if (widget.workouts.isEmpty) {
      if (mounted) {
         setState(() {
           _insights = [
             WorkoutInsight(
                type: InsightType.getStarted,
                title: 'Ready to begin!',
                message: 'Start your first workout to get personalized recommendations.',
                icon: '🚀',
             )
           ];
           _isLoading = false;
         });
      }
      return;
    }

    final insights = await _engine.analyzeWeeklyProgress(widget.workouts);
    
    if (mounted) {
      setState(() {
        _insights = insights;
        _isLoading = false;
      });
      
      // DISABLED: Gemini enrichment was making messages too short
      // Keep original descriptive messages instead
      // _enrichInsightsWithGemini(insights);
    }
  }
  
  Future<void> _enrichInsightsWithGemini(List<WorkoutInsight> insights) async {
    // DISABLED: Original messages are more descriptive than Gemini-generated ones
    // Gemini was creating too-short messages like "Targets" instead of full descriptions
    return;
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primary, AppTheme.accent],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'AI Insights',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'BETA',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Insights List
          if (_isLoading || widget.isLoadingWorkouts)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_insights.isEmpty)
            _buildEmptyState()
          else
            ..._insights.take(3).map((insight) => _buildInsightTile(insight)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text('🏋️', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Start training!',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  'Complete workouts to get personalized AI insights.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightTile(WorkoutInsight insight) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getInsightColor(insight.type).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getInsightColor(insight.type).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(insight.icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _getInsightColor(insight.type),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight.message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getInsightColor(InsightType type) {
    switch (type) {
      case InsightType.volumeUp:
      case InsightType.readyToProgress:
        return AppTheme.success;
      case InsightType.volumeDown:
      case InsightType.highFatigue:
        return AppTheme.error;
      case InsightType.muscleImbalance:
        return AppTheme.warning;
      case InsightType.onTrack:
      case InsightType.getStarted:
        return AppTheme.primary;
    }
  }
}
