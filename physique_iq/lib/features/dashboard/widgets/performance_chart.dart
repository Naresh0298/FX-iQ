import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/models/models.dart';

class PerformanceChart extends StatelessWidget {
  final List<Workout> workouts;

  const PerformanceChart({super.key, required this.workouts});

  @override
  Widget build(BuildContext context) {
    final data = _prepareChartData();
    
    final isDummyData = workouts.isEmpty;

    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.surfaceLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildLegend('Strength (kg)', AppTheme.primary),
              const SizedBox(width: 20),
              _buildLegend('Endurance (min)', AppTheme.accent),
              if (isDummyData) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Sample Data',
                    style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 20,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppTheme.surfaceLight,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    axisNameWidget: const Text('Volume (kg)', style: TextStyle(fontSize: 10)),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      interval: 100,
                      getTitlesWidget: (value, meta) {
                        // Convert normalized value back to strength
                        final strengthValue = _denormalizeStrength(value, data);
                        return Text(
                          strengthValue.toInt().toString(),
                          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                        );
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(
                    axisNameWidget: const Text('Duration (min)', style: TextStyle(fontSize: 10)),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: 20,
                      getTitlesWidget: (value, meta) {
                        // Convert normalized value back to endurance
                        final enduranceValue = _denormalizeEndurance(value, data);
                        return Text(
                          enduranceValue.toInt().toString(),
                          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < data.length) {
                          return Text(
                            data[index].label,
                            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  // Strength line (normalized to 0-100)
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) => 
                      FlSpot(e.key.toDouble(), _normalizeStrength(e.value.strength, data))
                    ).toList(),
                    isCurved: true,
                    color: AppTheme.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.primary.withOpacity(0.1),
                    ),
                  ),
                  // Endurance line (normalized to 0-100)
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) => 
                      FlSpot(e.key.toDouble(), _normalizeEndurance(e.value.endurance, data))
                    ).toList(),
                    isCurved: true,
                    color: AppTheme.accent,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.accent.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Normalize strength to 0-100 range
  double _normalizeStrength(double value, List<_ChartDataPoint> data) {
    final values = data.map((d) => d.strength).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max == min) return 50;
    return ((value - min) / (max - min)) * 100;
  }

  // Denormalize strength from 0-100 to actual value
  double _denormalizeStrength(double normalized, List<_ChartDataPoint> data) {
    final values = data.map((d) => d.strength).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max == min) return min;
    return min + (normalized / 100) * (max - min);
  }

  // Normalize endurance to 0-100 range
  double _normalizeEndurance(double value, List<_ChartDataPoint> data) {
    final values = data.map((d) => d.endurance).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max == min) return 50;
    return ((value - min) / (max - min)) * 100;
  }

  // Denormalize endurance from 0-100 to actual value
  double _denormalizeEndurance(double normalized, List<_ChartDataPoint> data) {
    final values = data.map((d) => d.endurance).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max == min) return min;
    return min + (normalized / 100) * (max - min);
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ],
    );
  }

  List<_ChartDataPoint> _prepareChartData() {
    // Sample data for visualization
    final sampleData = [
      _ChartDataPoint(label: 'W1', strength: 250, endurance: 30),
      _ChartDataPoint(label: 'W2', strength: 280, endurance: 35),
      _ChartDataPoint(label: 'W3', strength: 310, endurance: 32),
      _ChartDataPoint(label: 'W4', strength: 340, endurance: 38),
    ];

    if (workouts.isEmpty) {
      // Return dummy data for visualization when no workouts exist
      return sampleData;
    }
    
    final now = DateTime.now();
    final fourWeeksAgo = now.subtract(const Duration(days: 28));
    
    // Get workouts from last 4 weeks
    final recentWorkouts = workouts.where((w) => w.date.isAfter(fourWeeksAgo)).toList();
    if (recentWorkouts.isEmpty) {
      // Return dummy data if no recent workouts
      return sampleData;
    }
    
    // Group by week
    final weeklyData = <int, List<Workout>>{};
    for (var workout in recentWorkouts) {
      final weekIndex = now.difference(workout.date).inDays ~/ 7;
      weeklyData.putIfAbsent(weekIndex, () => []).add(workout);
    }
    
    // Always create 4 data points - fill gaps with sample data
    final dataPoints = <_ChartDataPoint>[];
    for (var i = 3; i >= 0; i--) {
      final weekWorkouts = weeklyData[i] ?? [];
      final weekLabel = 'W${4 - i}';
      
      if (weekWorkouts.isNotEmpty) {
        // Use real workout data
        final avgVolume = weekWorkouts.fold(0.0, (sum, w) => sum + w.totalVolume) / weekWorkouts.length;
        final avgDuration = weekWorkouts.fold(0, (sum, w) => sum + w.duration.inMinutes) / weekWorkouts.length;
        
        dataPoints.add(_ChartDataPoint(
          label: weekLabel,
          strength: avgVolume > 0 ? avgVolume : sampleData[3 - i].strength,
          endurance: avgDuration > 0 ? avgDuration.toDouble() : sampleData[3 - i].endurance,
        ));
      } else {
        // Use sample data for empty weeks to keep the line continuous
        dataPoints.add(_ChartDataPoint(
          label: weekLabel,
          strength: sampleData[3 - i].strength,
          endurance: sampleData[3 - i].endurance,
        ));
      }
    }
    
    return dataPoints;
  }
}

class _ChartDataPoint {
  final String label;
  final double strength;
  final double endurance;

  _ChartDataPoint({required this.label, required this.strength, required this.endurance});
}
