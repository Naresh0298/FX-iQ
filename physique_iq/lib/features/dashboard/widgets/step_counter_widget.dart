import 'package:flutter/material.dart';
import 'dart:async';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/services/pedometer_service.dart';

class StepCounterWidget extends StatefulWidget {
  final int? goalSteps;
  
  const StepCounterWidget({
    super.key,
    this.goalSteps = 10000,
  });

  @override
  State<StepCounterWidget> createState() => _StepCounterWidgetState();
}

class _StepCounterWidgetState extends State<StepCounterWidget> 
    with SingleTickerProviderStateMixin {
  final _pedometerService = PedometerService.instance;
  int _steps = 0;
  bool _isLoading = true;
  bool _isAvailable = false;
  String _status = 'unknown';
  StreamSubscription<int>? _stepSubscription;
  StreamSubscription<String>? _statusSubscription;
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _progressAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _initializePedometer();
  }

  @override
  void dispose() {
    _stepSubscription?.cancel();
    _statusSubscription?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializePedometer() async {
    final available = await _pedometerService.initialize();
    
    if (mounted) {
      setState(() {
        _isAvailable = available;
        _steps = _pedometerService.todaySteps;
        _isLoading = false;
      });
      
      _updateProgress();
    }

    if (available) {
      // Listen to step count updates
      _stepSubscription = _pedometerService.stepCountStream.listen((steps) {
        if (mounted) {
          setState(() => _steps = steps);
          _updateProgress();
        }
      });

      // Listen to pedestrian status
      _statusSubscription = _pedometerService.statusStream.listen((status) {
        if (mounted) {
          setState(() => _status = status);
        }
      });
    }
  }

  void _updateProgress() {
    final progress = _steps / (widget.goalSteps ?? 10000);
    
    _progressAnimation = Tween<double>(
      begin: _progressAnimation.value,
      end: progress.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goalSteps ?? 10000;
    final remaining = (goal - _steps).clamp(0, goal);
    final source = _isAvailable ? 'Phone Sensor' : 'Unavailable';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.success.withAlpha(51),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _status == 'walking' ? Icons.directions_walk : 
                  _status == 'stopped' ? Icons.accessibility_new : 
                  Icons.directions_walk,
                  color: AppTheme.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Today\'s Steps',
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _isAvailable 
                                ? AppTheme.success.withAlpha(51)
                                : AppTheme.warning.withAlpha(51),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            source,
                            style: TextStyle(
                              fontSize: 10,
                              color: _isAvailable 
                                  ? AppTheme.success
                                  : AppTheme.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _isLoading ? 'Loading...' : 
                      _isAvailable ? '$remaining to go' : 'Sensor not available',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_isLoading)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatNumber(_steps),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppTheme.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '/ ${_formatNumber(goal)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progressAnimation.value,
                  minHeight: 8,
                  backgroundColor: AppTheme.surfaceLight,
                  valueColor: AlwaysStoppedAnimation(
                    _getProgressColor(_progressAnimation.value),
                  ),
                ),
              );
            },
          ),
          
          // Show status if walking
          if (_isAvailable && _status == 'walking') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.success.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.success.withAlpha(51)),
              ),
              child: Row(
                children: [
                  Icon(Icons.directions_walk, size: 16, color: AppTheme.success),
                  const SizedBox(width: 8),
                  Text(
                    'Walking detected! Keep it up! 🚶',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          // Show unavailable message
          if (!_isAvailable && !_isLoading) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.warning.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.warning.withAlpha(51)),
              ),
              child: Row(
                children: [
                  Icon(Icons.sensors_off, size: 16, color: AppTheme.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Step sensor not available. Enable Activity Recognition permission in settings.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getProgressColor(double progress) {
    if (progress >= 1.0) return AppTheme.success;
    if (progress >= 0.7) return AppTheme.primary;
    if (progress >= 0.4) return AppTheme.warning;
    return AppTheme.error;
  }

  String _formatNumber(int number) {
    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}
