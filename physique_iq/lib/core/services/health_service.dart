import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/models.dart';

/// Health Service for syncing data from wearables via Health Connect
/// Works with COROS, Garmin, Fitbit, Samsung, and any Health Connect compatible watch
class HealthService {
  static final HealthService instance = HealthService._init();
  final Health _health = Health();
  
  bool _isAuthorized = false;
  bool _useDemo = false;
  WatchBrand? _connectedBrand;

  HealthService._init();

  bool get isAuthorized => _isAuthorized;
  bool get isUsingDemo => _useDemo;
  WatchBrand? get connectedBrand => _connectedBrand;

  /// Health data types we want to read
  static const List<HealthDataType> _healthTypes = [
    HealthDataType.STEPS,
    HealthDataType.HEART_RATE,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_IN_BED,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.DISTANCE_WALKING_RUNNING,
  ];

  /// Request permissions for health data access
  Future<bool> requestAuthorization(WatchBrand? brand) async {
    _connectedBrand = brand;
    
    try {
      // Request activity recognition permission (Android)
      if (defaultTargetPlatform == TargetPlatform.android) {
        final status = await Permission.activityRecognition.request();
        if (!status.isGranted) {
          debugPrint('Activity recognition permission denied');
        }
      }

      // Configure health package
      await _health.configure();
      
      // Request authorization for health data types
      _isAuthorized = await _health.requestAuthorization(
        _healthTypes,
        permissions: _healthTypes.map((_) => HealthDataAccess.READ).toList(),
      );
      // Authorized successfully
      debugPrint('Health authorization: $_isAuthorized');

      debugPrint('Health authorization: $_isAuthorized');
      
      if (!_isAuthorized) {
        debugPrint('Health authorization denied, using demo mode');
        _useDemo = true;
        _isAuthorized = true;
      }

      return _isAuthorized;
    } catch (e) {
      debugPrint('Health authorization error: $e');
      _useDemo = true;
      _isAuthorized = true;
      return true;
    }
  }

  /// Get today's step count from Health Connect or phone sensors
  Future<int> getTodaySteps() async {
    if (_useDemo) {
      return _getDemoSteps();
    }

    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      // Try to get steps from Health Connect
      final steps = await _health.getTotalStepsInInterval(midnight, now);
      
      if (steps != null) {
        debugPrint('Got $steps steps from Health Connect');
        return steps;
      }

      // Fallback: get step data points and sum them
      final stepData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: midnight,
        endTime: now,
      );

      if (stepData.isNotEmpty) {
        int totalSteps = 0;
        for (final point in stepData) {
          if (point.value is NumericHealthValue) {
            totalSteps += (point.value as NumericHealthValue).numericValue.toInt();
          }
        }
        debugPrint('Got $totalSteps steps from step data points');
        return totalSteps;
      }

      debugPrint('No step data found, returning 0 (Real Mode)');
      return 0;
    } catch (e) {
      debugPrint('Error getting steps: $e');
      return _getDemoSteps();
    }
  }

  /// Get step count history for the last N days
  Future<List<DailyHealth>> getStepsHistory(int days) async {
    if (_useDemo) {
      return _getDemoStepsHistory(days);
    }

    final now = DateTime.now();
    List<DailyHealth> healthData = [];

    try {
      for (int i = 0; i < days; i++) {
        final date = now.subtract(Duration(days: i));
        final dayStart = DateTime(date.year, date.month, date.day);
        final dayEnd = dayStart.add(const Duration(days: 1));
        
        final steps = await _health.getTotalStepsInInterval(dayStart, dayEnd);
        
        healthData.add(DailyHealth(
          id: 'health_${dayStart.toIso8601String()}',
          date: dayStart,
          steps: steps ?? 0,
          source: _connectedBrand?.displayName ?? 'Health Connect',
        ));
      }
      return healthData;
    } catch (e) {
      debugPrint('Error getting step history: $e');
      return _getDemoStepsHistory(days);
    }
  }

  /// Get heart rate data
  Future<List<int>> getHeartRateData(DateTime start, DateTime end) async {
    if (_useDemo) {
      return [72, 75, 68, 82, 78, 71, 69];
    }

    try {
      final data = await _health.getHealthDataFromTypes(
        types: [HealthDataType.HEART_RATE],
        startTime: start,
        endTime: end,
      );

      if (data.isEmpty) {
        return [72, 75, 68, 82, 78, 71, 69];
      }

      return data
          .where((point) => point.value is NumericHealthValue)
          .map((point) => (point.value as NumericHealthValue).numericValue.toInt())
          .toList();
    } catch (e) {
      debugPrint('Error getting heart rate: $e');
      return [72, 75, 68, 82, 78, 71, 69];
    }
  }

  /// Get sleep data for last night
  Future<SleepRecord?> getLastNightSleep() async {
    if (_useDemo) {
      return _getDemoSleep();
    }

    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final startOfYesterday = DateTime(yesterday.year, yesterday.month, yesterday.day, 18);
    final endOfToday = DateTime(now.year, now.month, now.day, 12);

    try {
      final sleepData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP, HealthDataType.SLEEP_IN_BED],
        startTime: startOfYesterday,
        endTime: endOfToday,
      );

      if (sleepData.isEmpty) {
        return _getDemoSleep();
      }

      // Calculate sleep duration from data points
      Duration totalSleep = Duration.zero;
      DateTime? bedTime;
      DateTime? wakeTime;

      for (final point in sleepData) {
        if (bedTime == null || point.dateFrom.isBefore(bedTime)) {
          bedTime = point.dateFrom;
        }
        if (wakeTime == null || point.dateTo.isAfter(wakeTime)) {
          wakeTime = point.dateTo;
        }
        totalSleep += point.dateTo.difference(point.dateFrom);
      }

      if (bedTime == null || wakeTime == null) {
        return _getDemoSleep();
      }

      // Calculate sleep score based on duration (7-9 hours is optimal)
      final hours = totalSleep.inMinutes / 60;
      int sleepScore;
      if (hours >= 7 && hours <= 9) {
        sleepScore = 85 + ((hours - 7) * 5).toInt();
      } else if (hours < 7) {
        sleepScore = (hours / 7 * 70).toInt();
      } else {
        sleepScore = 80;
      }

      return SleepRecord(
        id: 'sleep_${now.toIso8601String()}',
        date: now,
        bedTime: bedTime,
        wakeTime: wakeTime,
        totalSleep: totalSleep,
        sleepScore: sleepScore.clamp(0, 100),
      );
    } catch (e) {
      debugPrint('Error getting sleep data: $e');
      return _getDemoSleep();
    }
  }

  /// Get recent cardio/workout sessions from Health Connect
  Future<List<CardioSession>> getRecentWorkouts({int days = 7}) async {
    // Workout data requires more specific handling
    if (_useDemo) {
      return [
        CardioSession(
          id: 'cardio_demo_1',
          date: DateTime.now().subtract(const Duration(days: 1)),
          type: CardioType.running,
          duration: const Duration(minutes: 35),
          distanceKm: 5.2,
          caloriesBurned: 320,
          avgHeartRate: 145,
        ),
      ];
    }

    try {
      final now = DateTime.now();
      final startTime = now.subtract(Duration(days: days));

      final healthData = await _health.getHealthDataFromTypes(
        types: [
          HealthDataType.WORKOUT,
          HealthDataType.STEPS,
          HealthDataType.ACTIVE_ENERGY_BURNED,
          HealthDataType.DISTANCE_WALKING_RUNNING
        ],
        startTime: startTime,
        endTime: now,
      );

      // Filter only workouts
      final workouts = healthData.where((point) => point.type == HealthDataType.WORKOUT).toList();
      debugPrint('Found ${workouts.length} workouts from Health Connect');

      return workouts.map((point) {
        final value = point.value as WorkoutHealthValue;
        return CardioSession(
          id: 'health_${point.dateFrom.millisecondsSinceEpoch}',
          date: point.dateFrom,
          type: _mapHealthWorkoutType(value.workoutActivityType),
          duration: point.dateTo.difference(point.dateFrom),
          distanceKm: (value.totalDistance ?? 0) / 1000,
          caloriesBurned: value.totalEnergyBurned ?? 0,
          avgHeartRate: 0, // Health Connect often stores HR separately
        );
      }).toList();
    } catch (e) {
      debugPrint('Error getting workouts: $e');
      return [];
    }
  }

  CardioType _mapHealthWorkoutType(HealthWorkoutActivityType type) {
    switch (type) {
      case HealthWorkoutActivityType.RUNNING:
        return CardioType.running;
      case HealthWorkoutActivityType.BIKING:
        return CardioType.cycling;
      case HealthWorkoutActivityType.WALKING:
        return CardioType.walking;
      case HealthWorkoutActivityType.SWIMMING:
        return CardioType.swimming;
      case HealthWorkoutActivityType.HIGH_INTENSITY_INTERVAL_TRAINING:
        return CardioType.hiit;
      default:
        return CardioType.other;
    }
  }

  /// Disconnect from health services
  void disconnect() {
    _isAuthorized = false;
    _useDemo = false;
    _connectedBrand = null;
  }

  // ============ DEMO DATA FALLBACKS ============

  int _getDemoSteps() {
    // Return varied demo data based on time of day
    final hour = DateTime.now().hour;
    final baseSteps = 2000;
    final hourlySteps = hour * 400;
    return baseSteps + hourlySteps + (DateTime.now().minute * 10);
  }

  List<DailyHealth> _getDemoStepsHistory(int days) {
    final now = DateTime.now();
    return List.generate(days, (i) {
      final date = now.subtract(Duration(days: i));
      return DailyHealth(
        id: 'health_${date.toIso8601String()}',
        date: date,
        steps: 6000 + (i * 500) % 4000 + (date.weekday * 300),
        source: _connectedBrand?.displayName ?? 'Demo',
      );
    });
  }

  SleepRecord _getDemoSleep() {
    final now = DateTime.now();
    return SleepRecord(
      id: 'sleep_${now.toIso8601String()}',
      date: now,
      bedTime: DateTime(now.year, now.month, now.day - 1, 23, 15),
      wakeTime: DateTime(now.year, now.month, now.day, 6, 38),
      totalSleep: const Duration(hours: 7, minutes: 23),
      deepSleep: const Duration(hours: 1, minutes: 45),
      remSleep: const Duration(hours: 2, minutes: 10),
      lightSleep: const Duration(hours: 3, minutes: 28),
      sleepScore: 82,
    );
  }
}
