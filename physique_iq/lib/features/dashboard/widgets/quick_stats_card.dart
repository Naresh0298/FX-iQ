import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../workout/providers/workout_provider.dart';

class QuickStatsCard extends StatelessWidget {
  const QuickStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = context.watch<WorkoutProvider>().workouts;
    
    // Calculate stats
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 7));
    
    final thisWeekWorkoutsList = workouts.where((w) {
      return w.date.isAfter(weekStart) && w.date.isBefore(weekEnd);
    }).toList();
    
    final thisWeekWorkouts = thisWeekWorkoutsList.length;

    final totalVolume = thisWeekWorkoutsList.fold(0.0, (sum, w) => sum + w.totalVolume);
    
    final avgDuration = thisWeekWorkoutsList.isEmpty 
        ? Duration.zero 
        : Duration(seconds: thisWeekWorkoutsList.fold(0, (sum, w) => sum + w.duration.inSeconds) ~/ thisWeekWorkoutsList.length);

    return GlassCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildStat(context, 'This Week', '$thisWeekWorkouts', 'workouts', AppTheme.primary)),
              Container(width: 1, height: 50, color: AppTheme.surfaceLight),
              Expanded(child: _buildStat(context, 'Total Volume', _formatVolume(totalVolume), 'kg', AppTheme.accent)),
              Container(width: 1, height: 50, color: AppTheme.surfaceLight),
              Expanded(child: _buildStat(context, 'Avg Duration', '${avgDuration.inMinutes}', 'min', AppTheme.success)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(BuildContext context, String label, String value, String unit, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              unit,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatVolume(double volume) {
    if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(1)}k';
    }
    return volume.toInt().toString();
  }
}
