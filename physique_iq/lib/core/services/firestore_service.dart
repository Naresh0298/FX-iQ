import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// Firestore Service for cloud data synchronization
class FirestoreService {
  static final FirestoreService instance = FirestoreService._init();
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  FirestoreService._init();

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  // Collection references
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _workoutsCollection => 
      _usersCollection.doc(_userId).collection('workouts');
  CollectionReference get _cardioCollection => 
      _usersCollection.doc(_userId).collection('cardio_sessions');
  CollectionReference get _healthCollection => 
      _usersCollection.doc(_userId).collection('daily_health');

  // ============ USER PROFILE ============

  /// Save user profile to Firestore
  Future<void> saveUserProfile(UserProfile profile) async {
    if (_userId == null) return;
    
    try {
      await _usersCollection.doc(_userId).set({
        ...profile.toMap(),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving profile to Firestore: $e');
      rethrow;
    }
  }

  /// Get user profile from Firestore
  Future<UserProfile?> getUserProfile() async {
    if (_userId == null) return null;
    
    try {
      final doc = await _usersCollection.doc(_userId).get();
      if (!doc.exists) return null;
      
      return UserProfile.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error getting profile from Firestore: $e');
      return null;
    }
  }

  // ============ WORKOUTS ============

  /// Save workout to Firestore
  Future<void> saveWorkout(Workout workout) async {
    if (_userId == null) {
      debugPrint('⚠️ Firebase: Cannot save workout - user not logged in');
      return;
    }
    
    debugPrint('📤 Firebase: Saving workout ${workout.id} for user $_userId');
    
    try {
      final workoutData = {
        ...workout.toMap(),
        'exercises': workout.exercises.map((ex) => {
          'id': ex.id,
          'exerciseId': ex.exercise.id,
          'exerciseName': ex.exercise.name,
          'orderIndex': ex.orderIndex,
          'sets': ex.sets.map((s) => s.toMap()).toList(),
        }).toList(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      
      await _workoutsCollection.doc(workout.id).set(workoutData);
      debugPrint('✅ Firebase: Workout saved successfully to users/$_userId/workouts/${workout.id}');
    } catch (e) {
      debugPrint('❌ Firebase: Error saving workout: $e');
      rethrow;
    }
  }

  /// Get workouts from Firestore
  Future<List<Map<String, dynamic>>> getWorkouts({int limit = 50}) async {
    if (_userId == null) return [];
    
    try {
      final snapshot = await _workoutsCollection
          .orderBy('date', descending: true)
          .limit(limit)
          .get();
      
      return snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList();
    } catch (e) {
      debugPrint('Error getting workouts from Firestore: $e');
      return [];
    }
  }

  /// Stream workouts in real-time
  Stream<List<Map<String, dynamic>>> streamWorkouts({int limit = 50}) {
    if (_userId == null) return Stream.value([]);
    
    return _workoutsCollection
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
            .toList());
  }

  // ============ CARDIO SESSIONS ============

  /// Save cardio session to Firestore
  Future<void> saveCardioSession(CardioSession session) async {
    if (_userId == null) return;
    
    try {
      await _cardioCollection.doc(session.id).set({
        ...session.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving cardio to Firestore: $e');
      rethrow;
    }
  }

  /// Get cardio sessions from Firestore
  Future<List<CardioSession>> getCardioSessions({int limit = 50}) async {
    if (_userId == null) return [];
    
    try {
      final snapshot = await _cardioCollection
          .orderBy('date', descending: true)
          .limit(limit)
          .get();
      
      return snapshot.docs
          .map((doc) => CardioSession.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error getting cardio from Firestore: $e');
      return [];
    }
  }

  // ============ DAILY HEALTH ============

  /// Save daily health data to Firestore
  Future<void> saveDailyHealth(DailyHealth health) async {
    if (_userId == null) return;
    
    try {
      // Use date as document ID for upsert behavior
      final dateKey = health.date.toIso8601String().split('T')[0];
      await _healthCollection.doc(dateKey).set({
        ...health.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving health to Firestore: $e');
      rethrow;
    }
  }

  /// Get daily health history from Firestore
  Future<List<DailyHealth>> getHealthHistory({int days = 7}) async {
    if (_userId == null) return [];
    
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));
      final snapshot = await _healthCollection
          .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
          .orderBy('date', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => DailyHealth.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error getting health from Firestore: $e');
      return [];
    }
  }

  // ============ SYNC ============

  /// Sync local data to cloud (call after sign-in)
  Future<void> syncLocalToCloud({
    UserProfile? profile,
    List<Workout>? workouts,
    List<CardioSession>? cardioSessions,
  }) async {
    if (_userId == null) return;
    
    try {
      // Sync profile
      if (profile != null) {
        await saveUserProfile(profile);
      }
      
      // Sync workouts
      if (workouts != null) {
        for (final workout in workouts) {
          await saveWorkout(workout);
        }
      }
      
      // Sync cardio
      if (cardioSessions != null) {
        for (final session in cardioSessions) {
          await saveCardioSession(session);
        }
      }
      
      debugPrint('Local data synced to cloud successfully');
    } catch (e) {
      debugPrint('Error syncing to cloud: $e');
      rethrow;
    }
  }
}
