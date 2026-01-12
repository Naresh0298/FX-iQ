import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';

class UserProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  UserProfile? _userProfile;

  UserProfile? get userProfile => _userProfile;
  bool get isOnboarded => _userProfile != null;

  Future<void> loadUserProfile() async {
    _userProfile = await _db.getUserProfile();
    notifyListeners();
  }

  Future<void> saveUserProfile({
    required String name,
    required Gender gender,
    required double height,
    required double weight,
    double? currentWeight,
    double? goalWeight,
    double? weeklyWeightChangeRate,
    required ExperienceLevel experienceLevel,
    required TrainingStyle trainingStyle,
    required PhysiqueGoal physiqueGoal,
    List<MuscleGroup> focusAreas = const [],
    List<String> customFocusAreas = const [],
    int trainingDaysPerWeek = 4,
    bool trackCardio = false,
    bool trackSleep = false,
    bool trackSteps = false,
    WatchBrand? connectedWatch,
  }) async {
    final profile = UserProfile(
      id: _userProfile?.id ?? const Uuid().v4(),
      name: name,
      gender: gender,
      height: height,
      weight: weight,
      currentWeight: currentWeight,
      goalWeight: goalWeight,
      weeklyWeightChangeRate: weeklyWeightChangeRate ?? _userProfile?.weeklyWeightChangeRate ?? 0.5,
      experienceLevel: experienceLevel,
      trainingStyle: trainingStyle,
      physiqueGoal: physiqueGoal,
      focusAreas: focusAreas,
      customFocusAreas: customFocusAreas,
      trainingDaysPerWeek: trainingDaysPerWeek,
      trackCardio: trackCardio,
      trackSleep: trackSleep,
      trackSteps: trackSteps,
      connectedWatch: connectedWatch,
    );

    await _db.saveUserProfile(profile);
    _userProfile = profile;
    notifyListeners();
  }

  Future<void> updateCurrentWeight(double newWeight) async {
    if (_userProfile == null) return;
    
    // Optimistic update
    final updatedProfile = UserProfile(
      id: _userProfile!.id,
      name: _userProfile!.name,
      gender: _userProfile!.gender,
      height: _userProfile!.height,
      weight: _userProfile!.weight,
      currentWeight: newWeight,
      goalWeight: _userProfile!.goalWeight,
      weeklyWeightChangeRate: _userProfile!.weeklyWeightChangeRate,
      experienceLevel: _userProfile!.experienceLevel,
      trainingStyle: _userProfile!.trainingStyle,
      physiqueGoal: _userProfile!.physiqueGoal,
      focusAreas: _userProfile!.focusAreas,
      customFocusAreas: _userProfile!.customFocusAreas,
      trainingDaysPerWeek: _userProfile!.trainingDaysPerWeek,
      trackCardio: _userProfile!.trackCardio,
      trackSleep: _userProfile!.trackSleep,
      trackSteps: _userProfile!.trackSteps,
      connectedWatch: _userProfile!.connectedWatch,
      createdAt: _userProfile!.createdAt,
    );

    _userProfile = updatedProfile;
    notifyListeners(); // Immediate UI update

    // Persist
    await _db.saveUserProfile(updatedProfile);
  }
  
  Future<void> reloadUserProfile() async {
    _userProfile = await _db.getUserProfile();
    notifyListeners();
  }

  Future<void> updateFocusAreas(List<MuscleGroup> focusAreas, {List<String>? customFocusAreas}) async {
    if (_userProfile == null) return;
    
    await saveUserProfile(
      name: _userProfile!.name,
      gender: _userProfile!.gender,
      height: _userProfile!.height,
      weight: _userProfile!.weight,
      experienceLevel: _userProfile!.experienceLevel,
      trainingStyle: _userProfile!.trainingStyle,
      physiqueGoal: _userProfile!.physiqueGoal,
      focusAreas: focusAreas,
      customFocusAreas: customFocusAreas ?? _userProfile!.customFocusAreas,
      trainingDaysPerWeek: _userProfile!.trainingDaysPerWeek,
      trackCardio: _userProfile!.trackCardio,
      trackSleep: _userProfile!.trackSleep,
      trackSteps: _userProfile!.trackSteps,
      connectedWatch: _userProfile!.connectedWatch,
    );
  }

  Future<void> updateHealthSettings({
    bool? trackCardio,
    bool? trackSleep,
    bool? trackSteps,
    WatchBrand? connectedWatch,
  }) async {
    if (_userProfile == null) return;
    
    await saveUserProfile(
      name: _userProfile!.name,
      gender: _userProfile!.gender,
      height: _userProfile!.height,
      weight: _userProfile!.weight,
      experienceLevel: _userProfile!.experienceLevel,
      trainingStyle: _userProfile!.trainingStyle,
      physiqueGoal: _userProfile!.physiqueGoal,
      focusAreas: _userProfile!.focusAreas,
      customFocusAreas: _userProfile!.customFocusAreas,
      trainingDaysPerWeek: _userProfile!.trainingDaysPerWeek,
      trackCardio: trackCardio ?? _userProfile!.trackCardio,
      trackSleep: trackSleep ?? _userProfile!.trackSleep,
      trackSteps: trackSteps ?? _userProfile!.trackSteps,
      connectedWatch: connectedWatch ?? _userProfile!.connectedWatch,
    );
  }
}
