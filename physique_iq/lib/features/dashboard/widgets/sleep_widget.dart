import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../../../core/services/health_service.dart';

class SleepWidget extends StatefulWidget {
  const SleepWidget({super.key});

  @override
  State<SleepWidget> createState() => _SleepWidgetState();
}

class _SleepWidgetState extends State<SleepWidget> {
  final _healthService = HealthService.instance;
  SleepRecord? _lastNightSleep;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSleepData();
  }

  Future<void> _loadSleepData() async {
    if (_healthService.isAuthorized) {
      final sleep = await _healthService.getLastNightSleep();
      setState(() {
        _lastNightSleep = sleep;
        _isLoading = false;
      });
    } else {
      // Demo data
      setState(() {
        _lastNightSleep = SleepRecord(
          id: 'demo',
          date: DateTime.now(),
          bedTime: DateTime.now().subtract(const Duration(hours: 8)),
          wakeTime: DateTime.now(),
          totalSleep: const Duration(hours: 7, minutes: 23),
          deepSleep: const Duration(hours: 1, minutes: 45),
          remSleep: const Duration(hours: 2, minutes: 10),
          lightSleep: const Duration(hours: 3, minutes: 28),
          sleepScore: 82,
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return GlassCard(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: CircularProgressIndicator(
              color: AppTheme.primary.withAlpha(128),
            ),
          ),
        ),
      );
    }

    if (_lastNightSleep == null) {
      return GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(51),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bedtime, color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No sleep data available',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final sleep = _lastNightSleep!;
    final hours = sleep.totalSleep.inHours;
    final minutes = sleep.totalSleep.inMinutes % 60;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(51),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bedtime, color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Night\'s Sleep',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${_formatTime(sleep.bedTime)} - ${_formatTime(sleep.wakeTime)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Text(
                        '$hours',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'h ',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '$minutes',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'm',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (sleep.sleepScore != null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getScoreColor(sleep.sleepScore!).withAlpha(51),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Score: ${sleep.sleepScore}',
                        style: TextStyle(
                          color: _getScoreColor(sleep.sleepScore!),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (sleep.deepSleep != null || sleep.remSleep != null || sleep.lightSleep != null) ...[
            const SizedBox(height: 16),
            _buildSleepBreakdown(context, sleep),
          ],
        ],
      ),
    );
  }

  Widget _buildSleepBreakdown(BuildContext context, SleepRecord sleep) {
    final total = sleep.totalSleep.inMinutes.toDouble();
    final deep = sleep.deepSleep?.inMinutes.toDouble() ?? 0;
    final rem = sleep.remSleep?.inMinutes.toDouble() ?? 0;
    final light = sleep.lightSleep?.inMinutes.toDouble() ?? 0;

    return Column(
      children: [
        // Stacked bar
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                if (deep > 0)
                  Expanded(
                    flex: (deep / total * 100).round(),
                    child: Container(color: const Color(0xFF3D5A80)),
                  ),
                if (rem > 0)
                  Expanded(
                    flex: (rem / total * 100).round(),
                    child: Container(color: AppTheme.primary),
                  ),
                if (light > 0)
                  Expanded(
                    flex: (light / total * 100).round(),
                    child: Container(color: AppTheme.surfaceLight),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildLegendItem(context, 'Deep', '${(deep / 60).toStringAsFixed(1)}h', const Color(0xFF3D5A80)),
            _buildLegendItem(context, 'REM', '${(rem / 60).toStringAsFixed(1)}h', AppTheme.primary),
            _buildLegendItem(context, 'Light', '${(light / 60).toStringAsFixed(1)}h', AppTheme.surfaceLight),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(BuildContext context, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textMuted,
                fontSize: 10,
              ),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return AppTheme.success;
    if (score >= 60) return AppTheme.primary;
    if (score >= 40) return AppTheme.warning;
    return AppTheme.error;
  }
}
