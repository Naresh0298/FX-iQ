import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:pedometer_2/pedometer_2.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for tracking steps using the phone's built-in pedometer sensor
class PedometerService {
  static final PedometerService instance = PedometerService._init();
  
  final Pedometer _pedometer = Pedometer();
  StreamSubscription<int>? _stepCountSubscription;
  StreamSubscription<PedestrianStatus>? _pedestrianStatusSubscription;
  
  final _stepCountController = StreamController<int>.broadcast();
  final _statusController = StreamController<String>.broadcast();
  
  int _todaySteps = 0;
  bool _isAvailable = false;
  bool _isInitialized = false;
  String _pedestrianStatus = 'unknown';

  PedometerService._init();

  Stream<int> get stepCountStream => _stepCountController.stream;
  Stream<String> get statusStream => _statusController.stream;
  int get todaySteps => _todaySteps;
  bool get isAvailable => _isAvailable;
  String get pedestrianStatus => _pedestrianStatus;

  /// Initialize the pedometer service
  Future<bool> initialize() async {
    if (_isInitialized) return _isAvailable;

    try {
      // Request activity recognition permission on Android, sensors on iOS
      PermissionStatus status;
      if (Platform.isAndroid) {
        status = await Permission.activityRecognition.request();
      } else if (Platform.isIOS) {
        status = await Permission.sensors.request();
      } else {
        debugPrint('Pedometer not supported on this platform');
        _isAvailable = false;
        _isInitialized = true;
        return false;
      }

      if (!status.isGranted) {
        debugPrint('Activity recognition permission denied');
        _isAvailable = false;
        _isInitialized = true;
        return false;
      }

      // Load today's step count from history
      await _loadTodaySteps();

      // Start listening to step count stream (steps since boot)
      _stepCountSubscription = _pedometer.stepCountStream().listen(
        _onStepCount,
        onError: _onStepCountError,
      );

      // Start listening to pedestrian status
      _pedestrianStatusSubscription = _pedometer.pedestrianStatusStream().listen(
        _onPedestrianStatus,
        onError: _onPedestrianStatusError,
      );

      _isAvailable = true;
      _isInitialized = true;
      debugPrint('Pedometer initialized successfully');
      return true;
    } catch (e) {
      debugPrint('Pedometer initialization error: $e');
      _isAvailable = false;
      _isInitialized = true;
      return false;
    }
  }

  Future<void> _loadTodaySteps() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      
      // Use pedometer_2's getStepCount for today's steps
      final steps = await _pedometer.getStepCount(from: startOfDay, to: now);
      _todaySteps = steps;
      
      // Also store in SharedPreferences for backup
      final prefs = await SharedPreferences.getInstance();
      final today = _getDateKey(now);
      await prefs.setInt('step_count_$today', steps);
      
      debugPrint('Loaded today steps: $_todaySteps');
    } catch (e) {
      debugPrint('Error loading today steps: $e');
      // Fallback to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final today = _getDateKey(DateTime.now());
      _todaySteps = prefs.getInt('step_count_$today') ?? 0;
    }
  }

  void _onStepCount(int stepsSinceBoot) async {
    // stepCountStream returns steps since last boot
    // We need to convert this to today's steps
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      
      // Get accurate today's steps from the API
      final todaySteps = await _pedometer.getStepCount(from: startOfDay, to: now);
      _todaySteps = todaySteps;
      
      // Store for backup
      final prefs = await SharedPreferences.getInstance();
      final today = _getDateKey(now);
      await prefs.setInt('step_count_$today', todaySteps);
      
      // Broadcast the update
      _stepCountController.add(_todaySteps);
      
      debugPrint('Step count update: today=$_todaySteps (boot=$stepsSinceBoot)');
    } catch (e) {
      debugPrint('Error processing step count: $e');
    }
  }

  void _onStepCountError(error) {
    debugPrint('Pedometer step count error: $error');
    _stepCountController.addError(error);
  }

  void _onPedestrianStatus(PedestrianStatus status) {
    // PedestrianStatus is the status enum directly
    _pedestrianStatus = status.name;
    _statusController.add(_pedestrianStatus);
    debugPrint('Pedestrian status: $_pedestrianStatus');
  }

  void _onPedestrianStatusError(error) {
    debugPrint('Pedestrian status error: $error');
    _pedestrianStatus = 'unknown';
    _statusController.addError(error);
  }

  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get step count history for the last N days
  Future<Map<String, int>> getStepHistory(int days) async {
    final history = <String, int>{};
    final now = DateTime.now();
    
    try {
      for (int i = 0; i < days; i++) {
        final date = now.subtract(Duration(days: i));
        final startOfDay = DateTime(date.year, date.month, date.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));
        
        final steps = await _pedometer.getStepCount(from: startOfDay, to: endOfDay);
        history[_getDateKey(date)] = steps;
      }
    } catch (e) {
      debugPrint('Error getting step history: $e');
      // Fallback to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      for (int i = 0; i < days; i++) {
        final date = now.subtract(Duration(days: i));
        final key = _getDateKey(date);
        history[key] = prefs.getInt('step_count_$key') ?? 0;
      }
    }
    
    return history;
  }

  /// Force refresh today's step count
  Future<void> refresh() async {
    await _loadTodaySteps();
    _stepCountController.add(_todaySteps);
  }

  /// Clean up resources
  void dispose() {
    _stepCountSubscription?.cancel();
    _pedestrianStatusSubscription?.cancel();
    _stepCountController.close();
    _statusController.close();
  }
}
