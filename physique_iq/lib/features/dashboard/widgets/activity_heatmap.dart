import 'package:flutter/material.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../providers/dashboard_metrics_provider.dart';

class ActivityHeatmap extends StatefulWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime>? onDateSelected;

  const ActivityHeatmap({
    super.key,
    this.selectedDate,
    this.onDateSelected,
  });

  @override
  State<ActivityHeatmap> createState() => _ActivityHeatmapState();
}

class _ActivityHeatmapState extends State<ActivityHeatmap> {
  Map<DateTime, int>? _heatmapData;
  bool _isLoading = true;
  late DateTime _displayedWeekStart;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedWeekStart = _getStartOfWeek(now);
    _loadData();
  }

  // ... (keep existing _getStartOfWeek and _loadData methods)
  DateTime _getStartOfWeek(DateTime date) {
    return date.subtract(Duration(days: date.weekday % 7));
  }

  Future<void> _loadData() async {
    final provider = context.read<DashboardMetricsProvider>();
    final now = DateTime.now();
    // Load last 90 days to allow some history navigation
    final start = now.subtract(const Duration(days: 90));
    
    try {
      final data = await provider.getActivityHeatmapData(start, now);
      
      debugPrint('Heatmap data loaded: ${data.length} entries');
      
      if (mounted) {
        setState(() {
          _heatmapData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading heatmap data: $e');
      if (mounted) {
        setState(() {
          _heatmapData = {};
          _isLoading = false;
        });
      }
    }
  }

  void _navigateWeek(int weeks) {
    setState(() {
      _displayedWeekStart = _displayedWeekStart.add(Duration(days: 7 * weeks));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final now = DateTime.now();
    final startOfCurrentWeek = _getStartOfWeek(now);
    final isCurrentWeek = _displayedWeekStart.isAtSameMomentAs(startOfCurrentWeek);
    
    // Format Month Label
    final middleOfWeek = _displayedWeekStart.add(const Duration(days: 3));
    final monthLabel = _getMonthLabel(middleOfWeek);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.surfaceLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_month, color: AppTheme.primary, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    monthLabel,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () => _navigateWeek(-1),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.chevron_left, color: AppTheme.textMuted, size: 20),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      if (!isCurrentWeek) _navigateWeek(1);
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_right, 
                        color: isCurrentWeek ? AppTheme.surfaceLight : AppTheme.textMuted, 
                        size: 20
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (index) {
                  final date = _displayedWeekStart.add(Duration(days: index));
                  final dateKey = DateTime(date.year, date.month, date.day);
                  final score = _heatmapData?[dateKey] ?? 0;
                  final isToday = dateKey.year == now.year && 
                                dateKey.month == now.month && 
                                dateKey.day == now.day;
                  final isFuture = date.isAfter(now);
                  
                  // Check if selected
                  final isSelected = widget.selectedDate != null && 
                      widget.selectedDate!.year == date.year &&
                      widget.selectedDate!.month == date.month &&
                      widget.selectedDate!.day == date.day;
                  
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (!isFuture && widget.onDateSelected != null) {
                          widget.onDateSelected!(date);
                        }
                      },
                      child: Container(
                        color: Colors.transparent, // Hit testing
                        padding: EdgeInsets.only(right: index == 6 ? 0 : 6),
                        child: Column(
                          children: [
                            Text(
                              ['S', 'M', 'T', 'W', 'T', 'F', 'S'][index],
                              style: TextStyle(
                                fontSize: 10,
                                color: (isSelected || isToday) ? AppTheme.primary : AppTheme.textMuted,
                                fontWeight: (isSelected || isToday) ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            const SizedBox(height: 6),
                              AspectRatio(
                              aspectRatio: 1,
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isFuture 
                                      ? AppTheme.background 
                                      : (isSelected ? AppTheme.primary : _getColorForScore(score)),
                                  borderRadius: BorderRadius.circular(12),
                                  border: isSelected
                                      ? Border.all(color: Colors.white, width: 2)
                                      : isToday 
                                          ? Border.all(color: AppTheme.primary.withOpacity(0.5), width: 1)
                                          : null,
                                  boxShadow: isSelected ? [
                                    BoxShadow(
                                      color: AppTheme.primary.withOpacity(0.6),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                      offset: const Offset(0, 0),
                                    )
                                  ] : (score > 0 ? [
                                    BoxShadow(
                                      color: _getColorForScore(score).withOpacity(0.5),
                                      blurRadius: 8,
                                      offset: const Offset(0, 0),
                                    )
                                  ] : null),
                                ),
                                child: Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: (isFuture)
                                        ? AppTheme.textMuted.withOpacity(0.3)
                                        : (isSelected || score > 0 ? Colors.white : AppTheme.textMuted),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  String _getMonthLabel(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Color _getColorForScore(int score) {
    if (score == 0) return AppTheme.surfaceLight.withOpacity(0.1); // Inactive
    
    // Red Gradient for Activity
    if (score <= 2) return const Color(0xFFFF8A80).withOpacity(0.5); // Low (Red Accent 100)
    if (score <= 5) return const Color(0xFFFF5252).withOpacity(0.8); // Medium (Red Accent 200)
    if (score <= 8) return const Color(0xFFD50000); // High (Red Accent 700)
    return const Color(0xFFB71C1C); // Max (Red 900)
  }
}
