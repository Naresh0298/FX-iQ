import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';

class VolumeChart extends StatelessWidget {
  final List<double> dailyVolumes;
  final List<String> labels; // e.g. "Mon", "Tue"

  const VolumeChart({
    super.key,
    required this.dailyVolumes,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate percentage change (compare last 3 days vs previous 4 days)
    final percentChange = _calculatePercentChange();
    final isPositive = percentChange >= 0;
    final changeColor = isPositive ? AppTheme.success : AppTheme.error;
    final changeIcon = isPositive ? Icons.trending_up : Icons.trending_down;
    final changeText = '${isPositive ? '+' : ''}${percentChange.toStringAsFixed(0)}%';

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Volume Load',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (percentChange != 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: changeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(changeIcon, color: changeColor, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        changeText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: changeColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          AspectRatio(
            aspectRatio: 1.70,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1000,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.white.withOpacity(0.05),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < labels.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              labels[index],
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: _calculateInterval(dailyVolumes),
                      getTitlesWidget: (value, meta) {
                         if (value == 0) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Text(
                            '${(value / 1000).toStringAsFixed(0)}k',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                      reservedSize: 42,
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (dailyVolumes.length - 1).toDouble(),
                minY: 0,
                maxY: (dailyVolumes.reduce((curr, next) => curr > next ? curr : next) * 1.2),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(dailyVolumes.length, (index) {
                      return FlSpot(index.toDouble(), dailyVolumes[index]);
                    }),
                    isCurved: true,
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primary,
                        AppTheme.accent,
                      ],
                    ),
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primary.withOpacity(0.3),
                          AppTheme.primary.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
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

  double _calculateInterval(List<double> volumes) {
    if (volumes.isEmpty) return 2000;
    final maxVal = volumes.reduce((a, b) => a > b ? a : b);
    if (maxVal == 0) return 2000;
    
    // Aim for about 4-5 intervals
    final rawInterval = (maxVal * 1.2) / 5;
    
    // Round to nice number
    if (rawInterval > 5000) return 5000;
    if (rawInterval > 2000) return 2000;
    if (rawInterval > 1000) return 1000;
    return 500;
  }

  double _calculatePercentChange() {
    if (dailyVolumes.length < 2) return 0;
    
    // Compare second half vs first half of the week
    final midpoint = dailyVolumes.length ~/ 2;
    
    double firstHalfTotal = 0;
    double secondHalfTotal = 0;
    
    for (int i = 0; i < midpoint; i++) {
      firstHalfTotal += dailyVolumes[i];
    }
    for (int i = midpoint; i < dailyVolumes.length; i++) {
      secondHalfTotal += dailyVolumes[i];
    }
    
    if (firstHalfTotal == 0) {
      return secondHalfTotal > 0 ? 100 : 0;
    }
    
    return ((secondHalfTotal - firstHalfTotal) / firstHalfTotal) * 100;
  }
}
