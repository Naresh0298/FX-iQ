import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/models/models.dart';
import '../../auth/providers/user_provider.dart';

class WeightChart extends StatefulWidget {
  final Key? chartKey;
  
  const WeightChart({super.key, this.chartKey});

  @override
  State<WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<WeightChart> {
  List<WeightEntry> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWeightEntries();
  }

  @override
  void didUpdateWidget(covariant WeightChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload data if the chart key changed (meaning new entry was added)
    if (widget.chartKey != oldWidget.chartKey) {
      _loadWeightEntries();
    }
  }

  Future<void> _loadWeightEntries() async {
    setState(() => _isLoading = true);
    try {
      final entries = await DatabaseHelper.instance.getWeightEntries(limit: 30);
      if (mounted) {
        setState(() {
          _entries = entries;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final userProfile = userProvider.userProfile;
    
    if (_isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_entries.isEmpty) {
      return Container(
        height: 200,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.surfaceLight),
        ),
        child: const Center(
          child: Text('Log your first weight entry to see the trend'),
        ),
      );
    }

    // 1. Pre-process entries to ensure only one entry per day (taking the latest)
    final Map<String, WeightEntry> uniqueEntries = {};
    for (var entry in _entries) {
      final key = '${entry.date.year}-${entry.date.month}-${entry.date.day}';
      // Since _entries is likely loaded by date DESC, we want the first one we encounter (latest)
      // or if we iterate reversed, we keep updating. 
      // Let's assume _entries is date DESC. 
      if (!uniqueEntries.containsKey(key)) {
        uniqueEntries[key] = entry;
      }
    }
    final sortedEntries = uniqueEntries.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date)); // Sort old -> new

    // Calculate projected points for auto-scaling
    final projectedSpots = _calculateProjectedSpots(sortedEntries, userProfile);
    
    // Determine Min/Max Weight including both actual and projected data
    double dataMin = double.infinity;
    double dataMax = double.negativeInfinity;
    
    if (sortedEntries.isNotEmpty) {
      final actualMin = sortedEntries.map((e) => e.weight).reduce((a, b) => a < b ? a : b);
      final actualMax = sortedEntries.map((e) => e.weight).reduce((a, b) => a > b ? a : b);
      dataMin = actualMin;
      dataMax = actualMax;
    }

    // Include projected points in range calculation
    for (final spot in projectedSpots) {
      if (spot.y < dataMin) dataMin = spot.y;
      if (spot.y > dataMax) dataMax = spot.y;
    }
    
    // Add comfortable padding
    double minWeight = (dataMin == double.infinity ? 0 : dataMin) - 2.0;
    double maxWeight = (dataMax == double.negativeInfinity ? 100 : dataMax) + 2.0;
    
    // Safety check for invalid range
    if (minWeight.isNaN || minWeight.isInfinite) minWeight = 0;
    if (maxWeight.isNaN || maxWeight.isInfinite) maxWeight = 100;
    if (maxWeight <= minWeight) maxWeight = minWeight + 10;
    
    // Calculate dynamic interval to avoid drawing thousands of lines
    final range = maxWeight - minWeight;
    double interval = 1.0;
    if (range > 100) interval = 20.0;
    else if (range > 50) interval = 10.0;
    else if (range > 20) interval = 5.0;
    else if (range > 10) interval = 2.0;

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
              const Icon(Icons.show_chart, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Weight Trend',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBgColor: AppTheme.surface.withOpacity(0.9),
                    tooltipRoundedRadius: 8,
                    tooltipPadding: const EdgeInsets.all(12),
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((LineBarSpot touchedSpot) {
                        final index = touchedSpot.x.toInt();
                        String dateText = '';
                        String weightText = '${touchedSpot.y.toStringAsFixed(1)} kg';
                        TextStyle textStyle = const TextStyle(
                          color: Colors.white, 
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        );

                        if (index < sortedEntries.length) {
                          // Actual data
                          dateText = DateFormat('MMM d').format(sortedEntries[index].date);
                        } else {
                          // Projected data
                          final lastEntryDate = sortedEntries.isNotEmpty 
                              ? sortedEntries.last.date 
                              : DateTime.now();
                          final weeksAhead = index - (sortedEntries.length - 1);
                          final projectedDate = lastEntryDate.add(Duration(days: weeksAhead * 7));
                          
                          dateText = 'Exp: ${DateFormat('MMM d').format(projectedDate)}';
                          textStyle = const TextStyle(
                            color: AppTheme.accent, 
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          );
                        }

                        return LineTooltipItem(
                          '$dateText\n$weightText',
                          textStyle,
                          textAlign: TextAlign.center,
                        );
                      }).toList();
                    },
                  ),
                ),
                clipData: FlClipData.all(), // Prevent drawing outside chart area
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppTheme.surfaceLight,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.toInt()} kg',
                        style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                      ),
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1, // check every index
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        
                        // Handle Actual Data Labels
                        if (index >= 0 && index < sortedEntries.length) {
                          // Determine density based on total points (actual + projected)
                          final totalPoints = sortedEntries.length + 4; // approx 4 weeks projection
                          final labelInterval = totalPoints > 10 ? 2 : 1;

                          if (index % labelInterval == 0) {
                             return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                DateFormat('M/d').format(sortedEntries[index].date),
                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            ); 
                          }
                        } 
                        // Handle Projected Data Labels
                        else if (index >= sortedEntries.length && sortedEntries.isNotEmpty) {
                           final lastEntryDate = sortedEntries.last.date;
                           final weeksAhead = index - (sortedEntries.length - 1);
                           // Only show label if it's a significant interval (e.g. every 2 weeks or last point)
                           if (weeksAhead % 2 == 0) {
                             final projectedDate = lastEntryDate.add(Duration(days: weeksAhead * 7));
                             return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                DateFormat('M/d').format(projectedDate),
                                style: const TextStyle(fontSize: 10, color: AppTheme.accent),
                              ),
                            );
                           }
                        }
                        
                        return const SizedBox();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minY: minWeight,
                maxY: maxWeight,
                lineBarsData: [
                  LineChartBarData(
                    spots: sortedEntries.asMap().entries.map((e) => 
                      FlSpot(e.key.toDouble(), e.value.weight)
                    ).toList(),
                    isCurved: true,
                    color: AppTheme.success,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: AppTheme.success,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.success.withOpacity(0.1),
                    ),
                  ),
                  // Projected target weight line
                  if (projectedSpots.isNotEmpty)
                    LineChartBarData(
                      spots: projectedSpots,
                      isCurved: false,
                      color: AppTheme.accent.withOpacity(0.6),
                      barWidth: 2,
                      dashArray: [5, 5],
                      dotData: FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _calculateProjectedSpots(List<WeightEntry> sortedEntries, UserProfile? userProfile) {
    if (userProfile == null || 
        userProfile.goalWeight == null ||
        sortedEntries.isEmpty) {
      return [];
    }
    
    // Project from the MOST RECENT entry (current status)
    final startWeight = sortedEntries.last.weight;
    final startIndex = sortedEntries.length - 1;
    final goalWeight = userProfile.goalWeight!;
    final weeklyRate = userProfile.weeklyWeightChangeRate;
    
    // Skip if already at goal
    if ((startWeight - goalWeight).abs() < 0.1) {
      return [];
    }
    
    // Calculate weeks needed
    final totalChange = (goalWeight - startWeight).abs();
    // weeklyRate is kg/week. 
    // We can assume each X-axis unit is 1 "entry". But entries might not be weekly.
    // If we want to show strict weekly progress, we need to map X-axis to time.
    // However, the current chart maps X-axis to "Entry Index". 
    // This is a flaw in the current chart design if entries are irregular.
    // For now, to keep consistency with the existing simple design, we'll assume
    // we just want to show a "future trend" line extending to the right.
    // Since we don't know the future dates of entries, we'll arbitrarily spacing them.
    // Let's assume 1 unit on X-axis = 1 week for the projection part.
    
    final projectedPoints = <FlSpot>[];
    final isGaining = goalWeight > startWeight;
    
    // Add starting point
    projectedPoints.add(FlSpot(startIndex.toDouble(), startWeight));

    // Project 4 "units" (weeks) ahead
    final projectionWeeks = 4;
    
    for (int i = 1; i <= projectionWeeks; i++) {
      final projectedWeight = startWeight + (weeklyRate * i * (isGaining ? 1 : -1));
      
      // Clamp
      final clampedWeight = isGaining
          ? projectedWeight.clamp(startWeight, goalWeight)
          : projectedWeight.clamp(goalWeight, startWeight);
      
      projectedPoints.add(FlSpot((startIndex + i).toDouble(), clampedWeight));
      
      if ((isGaining && clampedWeight >= goalWeight) || 
          (!isGaining && clampedWeight <= goalWeight)) {
        break;
      }
    }
    
    return projectedPoints;
  }
}

// Weight Entry Model (matching home_screen.dart)

