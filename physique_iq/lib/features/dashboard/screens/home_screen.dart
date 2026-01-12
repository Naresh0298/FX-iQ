import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite/sqflite.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../auth/providers/user_provider.dart';
import '../../workout/providers/workout_provider.dart';
import '../../workout/screens/workout_screen.dart';
import '../../workout/screens/workout_details_screen.dart';
import '../../health/screens/cardio_logging_screen.dart';
import '../../health/providers/cardio_provider.dart';
import '../widgets/muscle_heatmap.dart';
import '../widgets/quick_stats_card.dart';
import '../widgets/health_recovery_panel.dart';
import '../widgets/volume_chart.dart';
import '../widgets/performance_chart.dart';
import '../widgets/weight_chart.dart';
import '../widgets/ai_insights_card.dart';
import '../widgets/activity_heatmap.dart';
import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/services/auth_service.dart';



class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WorkoutProvider>().loadWorkouts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F1020),
              AppTheme.background,
            ],
          ),
        ),
        child: SafeArea(
          child: IndexedStack(
            index: _currentIndex,
            children: const [
              _DashboardTab(),
              _WorkoutsTab(),
              _ProgressTab(),
              _ProfileTab(),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton(
      onPressed: () => _startWorkout(context),
      backgroundColor: AppTheme.primary,
      child: const Icon(Icons.add, size: 32),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: AppTheme.textMuted,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.fitness_center_outlined),
            activeIcon: Icon(Icons.fitness_center),
            label: 'Workouts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.trending_up_outlined),
            activeIcon: Icon(Icons.trending_up),
            label: 'Progress',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _startWorkout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allow full height if needed and better scrolling
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => _StartWorkoutSheet(scrollController: scrollController),
      ),
    );
  }
}

class _StartWorkoutSheet extends StatelessWidget {
  final ScrollController scrollController;
  
  const _StartWorkoutSheet({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().userProfile;
    final showCardio = user?.trackCardio == true;
    
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textMuted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Start Workout',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          
          Text('Splits', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 8),
          _buildWorkoutOption(context, 'Upper Body', 'Chest, Back, Shoulders, Arms', Icons.arrow_upward),
          const SizedBox(height: 8),
          _buildWorkoutOption(context, 'Lower Body', 'Quads, Hams, Glutes, Calves', Icons.arrow_downward),
          const SizedBox(height: 8),
          _buildWorkoutOption(context, 'Push Day', 'Chest, Shoulders, Triceps', Icons.fitness_center),
          const SizedBox(height: 8),
          _buildWorkoutOption(context, 'Pull Day', 'Back, Biceps, Rear Delts', Icons.rowing),
          
          const SizedBox(height: 16),
          Text('Body Parts', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChipOption(context, 'Chest'),
              _buildChipOption(context, 'Back'),
              _buildChipOption(context, 'Shoulders'),
              _buildChipOption(context, 'Biceps'),
              _buildChipOption(context, 'Triceps'),
              _buildChipOption(context, 'Legs'),
              _buildChipOption(context, 'Abs'),
            ],
          ),

          const SizedBox(height: 24),
          Divider(color: AppTheme.surfaceLight),
          const SizedBox(height: 12),
          
          _buildWorkoutOption(
            context,
            'Custom Workout',
            'Build your own session from scratch',
            Icons.edit,
          ),
          
          // Cardio option
          if (showCardio) ...[
            const SizedBox(height: 12),
            _buildCardioOption(context),
          ],
          
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildChipOption(BuildContext context, String title) {
    return ActionChip(
      label: Text(title),
      backgroundColor: AppTheme.surfaceLight,
      labelStyle: const TextStyle(color: Colors.white),
      onPressed: () {
        Navigator.pop(context);
        context.read<WorkoutProvider>().startWorkout('$title Workout');
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WorkoutScreen()),
        );
      },
    );
  }

  Widget _buildCardioOption(BuildContext context) {
    return GlassCard(
      onTap: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CardioLoggingScreen()),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.directions_run, color: AppTheme.success),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Log Cardio',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Running, cycling, HIIT & more',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        ],
      ),
    );
  }

  Widget _buildWorkoutOption(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return GlassCard(
      onTap: () {
        Navigator.pop(context);
        context.read<WorkoutProvider>().startWorkout(title);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WorkoutScreen()),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        ],
      ),
    );
  }
}



// Dashboard Tab
// Dashboard Tab
// Dashboard Tab
class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final workoutProvider = context.watch<WorkoutProvider>();
    final profile = userProvider.userProfile;
    final userName = profile?.name.split(' ').first ?? 'Athlete';
    
    // Calculate metrics
    final progressScores = _calculateProgressScores(workoutProvider.workouts);
    final progressionData = _calculateMuscleProgression(workoutProvider.workouts);
    final dailyVolumes = _getWeeklyVolumeHistory(workoutProvider.workouts);
    final dateLabels = _getWeeklyDateLabels();
    final showHealth = profile?.trackSteps == true || profile?.trackSleep == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $userName',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    'Welcome back',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.surfaceLight,
                child: Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : 'A',
                  style: const TextStyle(color: AppTheme.primary),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          const QuickStatsCard(),
          
          const SizedBox(height: 24),
          AIInsightsCard(
            workouts: workoutProvider.workouts,
            isLoadingWorkouts: workoutProvider.isLoading || !workoutProvider.isInitialized,
          ),
          
          const SizedBox(height: 24),
          
          Text(
            'Volume Monitoring',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          VolumeChart(dailyVolumes: dailyVolumes, labels: dateLabels),
          
          if (showHealth) ...[
            const SizedBox(height: 24),
            Text(
              'Health & Recovery',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            const HealthRecoveryPanel(),
          ],
          
          const SizedBox(height: 24),
          Text(
            'Muscle Progression',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          progressScores.isEmpty
              ? GlassCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.fitness_center_outlined,
                            size: 48,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No workout data yet',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Complete workouts to see muscle progression',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : MuscleHeatmap(
                  progressScores: progressScores,
                  progressionData: progressionData,
                ),
          
          const SizedBox(height: 24),
          _buildRecentWorkouts(context),
          
          const SizedBox(height: 32),

          const SizedBox(height: 48),
        ],
      ),
    );
  }



  Widget _buildRecentWorkouts(BuildContext context) {
    final workouts = context.watch<WorkoutProvider>().workouts;
    final cardioSessions = context.watch<CardioProvider>().sessions;
    final db = DatabaseHelper.instance;
    
    // Combine and sort by date
    final List<dynamic> allActivities = [...workouts, ...cardioSessions];
    allActivities.sort((a, b) => b.date.compareTo(a.date));
    final recentActivities = allActivities.take(3).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Workouts',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (recentActivities.isEmpty)
          GlassCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Icon(
                      Icons.fitness_center_outlined,
                      size: 48,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No workouts yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Start your first workout!',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),

                  ],
                ),
              ),
            ),
          )
        else
          ...recentActivities.map((activity) {
            final isCardio = activity is CardioSession;
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: isCardio
                  ? Dismissible(
                      key: Key((activity as CardioSession).id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.error,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Cardio Session'),
                            content: const Text('Are you sure you want to delete this cardio session?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
                              ),
                            ],
                          ),
                        );
                      },
                      onDismissed: (direction) async {
                        final cardioProvider = Provider.of<CardioProvider>(context, listen: false);
                        await cardioProvider.deleteSession((activity as CardioSession).id);
                      },
                      child: _buildActivityCard(context, activity, isCardio),
                    )
                  : _buildActivityCard(context, activity, isCardio),
            );
          }),
      ],
    );
  }

  Widget _buildActivityCard(BuildContext context, dynamic activity, bool isCardio) {
    return GlassCard(
      onTap: isCardio ? () async {
        // Show delete dialog for cardio
        final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text((activity as CardioSession).type.displayName),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${activity.duration.inMinutes} minutes'),
                Text('${activity.distanceKm?.toStringAsFixed(1) ?? '---'} km'),
                if (activity.caloriesBurned != null)
                  Text('${activity.caloriesBurned} calories'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
              ),
            ],
          ),
        );
        
        if (shouldDelete == true && context.mounted) {
          final cardioProvider = Provider.of<CardioProvider>(context, listen: false);
          await cardioProvider.deleteSession((activity as CardioSession).id);
        }
      } : () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WorkoutDetailsScreen(workout: activity as Workout),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isCardio ? AppTheme.success : AppTheme.accent).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCardio ? Icons.directions_run : Icons.fitness_center,
              color: isCardio ? AppTheme.success : AppTheme.accent,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCardio 
                      ? (activity as CardioSession).type.displayName
                      : (activity as Workout).name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  isCardio
                      ? '${(activity as CardioSession).duration.inMinutes} min • ${activity.distanceKm?.toStringAsFixed(1) ?? '---'} km'
                      : '${(activity as Workout).exercises.length} exercises • ${activity.totalVolume.toStringAsFixed(0)} kg volume',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isCardio ? Icons.more_vert : Icons.chevron_right, 
            color: AppTheme.textMuted
          ),
        ],
      ),
    );
  }

  /// Calculate Progressive Overload Scores per muscle
  /// 
  /// Algorithm:
  /// 1. Calculate this week's total volume (weight × reps) per muscle
  /// 2. Calculate last week's total volume per muscle  
  /// 3. Score = (thisWeekVolume / lastWeekVolume) × 100
  /// 
  /// Interpretation:
  /// - 100% = Maintaining same volume (baseline)
  /// - >100% = Progressive overload achieved! (e.g., 115% = 15% more volume)
  /// - <100% = Volume decreased (e.g., 85% = 15% less volume)
  /// - For new muscles (no last week data): shows 100% as starting point
  Map<MuscleGroup, double> _calculateProgressScores(List<Workout> workouts) {
    final now = DateTime.now();
    final currentWeekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final currentWeekEnd = currentWeekStart.add(const Duration(days: 7));
    final lastWeekStart = currentWeekStart.subtract(const Duration(days: 7));
    
    // Get workouts for each week
    final currentWeekWorkouts = workouts.where((w) {
      return w.date.isAfter(currentWeekStart) && w.date.isBefore(currentWeekEnd);
    }).toList();
    
    final lastWeekWorkouts = workouts.where((w) {
      return w.date.isAfter(lastWeekStart) && w.date.isBefore(currentWeekStart);
    }).toList();
    
    // Calculate actual volume (weight × reps) per muscle
    final currentVolumes = _calculateActualVolume(currentWeekWorkouts);
    final lastVolumes = _calculateActualVolume(lastWeekWorkouts);
    
    final Map<MuscleGroup, double> scores = {};
    
    // Calculate percentage scores
    for (final muscle in currentVolumes.keys) {
      final currentVol = currentVolumes[muscle] ?? 0.0;
      final lastVol = lastVolumes[muscle] ?? 0.0;
      
      if (currentVol == 0) {
        // No activity this week
        continue;
      } else if (lastVol == 0) {
        // New muscle being worked - treat as 100% baseline
        scores[muscle] = 100.0;
      } else {
        // Calculate percentage: (current / last) × 100
        scores[muscle] = (currentVol / lastVol) * 100;
      }
    }
    
    return scores;
  }
  
  /// Calculate actual volume (weight × reps) per muscle group
  Map<MuscleGroup, double> _calculateActualVolume(List<Workout> workouts) {
    final Map<MuscleGroup, double> volumeData = {};
    
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        final primaryMuscle = exercise.exercise.primaryMuscle;
        
        // Sum up volume: weight × reps for each set
        double exerciseVolume = 0;
        for (final set in exercise.sets) {
          if (!set.isWarmup) {
            // For bodyweight exercises, use a nominal value (e.g., 50kg equivalent)
            final weight = set.isBodyWeight ? 50.0 : set.weight;
            exerciseVolume += weight * set.reps;
          }
        }
        
        volumeData[primaryMuscle] = (volumeData[primaryMuscle] ?? 0) + exerciseVolume;
        
        // Secondary muscles get ~40% contribution
        for (final secondaryMuscle in exercise.exercise.secondaryMuscles) {
          volumeData[secondaryMuscle] = (volumeData[secondaryMuscle] ?? 0) + (exerciseVolume * 0.4);
        }
      }
    }
    
    return volumeData;
  }

  Map<MuscleGroup, ProgressionType> _calculateMuscleProgression(List<Workout> workouts) {
    final now = DateTime.now();
    final currentWeekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final currentWeekEnd = currentWeekStart.add(const Duration(days: 7));
    final lastWeekStart = currentWeekStart.subtract(const Duration(days: 7));
    
    final currentWeekWorkouts = workouts.where((w) {
      return w.date.isAfter(currentWeekStart) && w.date.isBefore(currentWeekEnd);
    }).toList();
    
    final lastWeekWorkouts = workouts.where((w) {
      return w.date.isAfter(lastWeekStart) && w.date.isBefore(currentWeekStart);
    }).toList();
    
    final currentVolumes = _calculateVolumesForWorkouts(currentWeekWorkouts);
    final lastVolumes = _calculateVolumesForWorkouts(lastWeekWorkouts);
    
    final Map<MuscleGroup, ProgressionType> progression = {};
    
    for (final muscle in currentVolumes.keys) {
      final currentSets = currentVolumes[muscle] ?? 0;
      final lastSets = lastVolumes[muscle] ?? 0;
      
      if (currentSets == 0) {
        progression[muscle] = ProgressionType.none;
      } else if (lastSets == 0) {
        progression[muscle] = ProgressionType.steady;
      } else {
        final change = (currentSets - lastSets) / lastSets;
        if (change > 0.15) {
          progression[muscle] = ProgressionType.improving;
        } else if (change < -0.15) {
          progression[muscle] = ProgressionType.declining;
        } else {
          progression[muscle] = ProgressionType.steady;
        }
      }
    }
    
    return progression;
  }

  Map<MuscleGroup, int> _calculateVolumesForWorkouts(List<Workout> workouts) {
    final Map<MuscleGroup, int> volumeData = {};
    
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        final primaryMuscle = exercise.exercise.primaryMuscle;
        final setCount = exercise.sets.where((s) => !s.isWarmup).length;
        
        volumeData[primaryMuscle] = (volumeData[primaryMuscle] ?? 0) + setCount;
        
        for (final secondaryMuscle in exercise.exercise.secondaryMuscles) {
          volumeData[secondaryMuscle] = (volumeData[secondaryMuscle] ?? 0) + (setCount ~/ 2);
        }
      }
    }
    
    return volumeData;
  }

  List<double> _getWeeklyVolumeHistory(List<Workout> workouts) {
    final now = DateTime.now();
    final List<double> dailyVolumes = List.filled(7, 0.0);
    
    for (final workout in workouts) {
      final daysDiff = now.difference(workout.date).inDays;
      if (daysDiff >= 0 && daysDiff < 7) {
        final index = 6 - daysDiff;
        dailyVolumes[index] += workout.totalVolume;
      }
    }
    
    return dailyVolumes;
  }

  List<String> _getWeeklyDateLabels() {
    final now = DateTime.now();
    final List<String> labels = [];
    
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      labels.add(_getDayLabel(date.weekday));
    }
    
    return labels;
  }

  String _getDayLabel(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return '';
    }
  }
}

// Workouts Tab
class _WorkoutsTab extends StatefulWidget {
  const _WorkoutsTab();

  @override
  State<_WorkoutsTab> createState() => _WorkoutsTabState();
}

class _WorkoutsTabState extends State<_WorkoutsTab> {
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final workouts = context.watch<WorkoutProvider>().workouts;
    final cardioSessions = context.watch<CardioProvider>().sessions;
    
    // Combine and sort by date
    List<dynamic> allActivities = [...workouts, ...cardioSessions];
    allActivities.sort((a, b) => b.date.compareTo(a.date));

    // Filter by selected date
    if (_selectedDate != null) {
      allActivities = allActivities.where((activity) {
        final date = activity.date;
        return date.year == _selectedDate!.year &&
               date.month == _selectedDate!.month &&
               date.day == _selectedDate!.day;
      }).toList();
    }
        
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: ActivityHeatmap(
            selectedDate: _selectedDate,
            onDateSelected: (date) {
              setState(() {
                // Toggle selection
                if (_selectedDate != null && 
                    date.year == _selectedDate!.year &&
                    date.month == _selectedDate!.month &&
                    date.day == _selectedDate!.day) {
                  _selectedDate = null;
                } else {
                  _selectedDate = date;
                }
              });
            },
          ),
        ),
        Expanded(
          child: allActivities.isEmpty
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.fitness_center_outlined,
                        size: 64,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _selectedDate != null 
                            ? 'No workouts on this day' 
                            : 'No workouts yet',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedDate != null
                            ? 'Select another date or clear selection'
                            : 'Start your first workout to see it here!',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: allActivities.length,
                itemBuilder: (context, index) {
                  final activity = allActivities[index];
                  final isCardio = activity is CardioSession;
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: isCardio
                        ? Dismissible(
                            key: Key((activity as CardioSession).id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.error,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            confirmDismiss: (direction) async {
                              return await showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete Cardio Session'),
                                  content: const Text('Are you sure you want to delete this cardio session?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
                                    ),
                                  ],
                                ),
                              );
                            },
                            onDismissed: (direction) async {
                              final cardioProvider = Provider.of<CardioProvider>(context, listen: false);
                              await cardioProvider.deleteSession((activity as CardioSession).id);
                            },
                            child: _buildWorkoutHistoryCard(context, activity, isCardio),
                          )
                        : _buildWorkoutHistoryCard(context, activity, isCardio),
                  );
                },
              ),
        ),
      ],
    );
  }

  Widget _buildWorkoutHistoryCard(BuildContext context, dynamic activity, bool isCardio) {
    return GlassCard(
      onTap: isCardio ? () async {
        // Show delete dialog for cardio
        final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text((activity as CardioSession).type.displayName),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Date: ${_formatDate(activity.date)}'),
                const SizedBox(height: 8),
                Text('Duration: ${activity.duration.inMinutes} minutes'),
                Text('Distance: ${activity.distanceKm?.toStringAsFixed(1) ?? '---'} km'),
                if (activity.caloriesBurned != null)
                  Text('Calories: ${activity.caloriesBurned}'),
                if (activity.avgHeartRate != null)
                  Text('Avg HR: ${activity.avgHeartRate} bpm'),
                if (activity.notes != null && activity.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Notes: ${activity.notes}'),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
              ),
            ],
          ),
        );
        
        if (shouldDelete == true && context.mounted) {
          final cardioProvider = Provider.of<CardioProvider>(context, listen: false);
          await cardioProvider.deleteSession((activity as CardioSession).id);
        }
      } : () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WorkoutDetailsScreen(workout: activity as Workout),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (isCardio ? AppTheme.success : AppTheme.primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCardio ? Icons.directions_run : Icons.fitness_center,
                  color: isCardio ? AppTheme.success : AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCardio
                          ? (activity as CardioSession).type.displayName
                          : (activity as Workout).name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isCardio
                          ? _formatDate((activity as CardioSession).date)
                          : _formatDate((activity as Workout).date),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCardio)
                const Icon(
                  Icons.chevron_right,
                  color: AppTheme.textMuted,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: isCardio
                ? _buildCardioStats(context, activity as CardioSession)
                : _buildWorkoutStats(context, activity as Workout),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCardioStats(BuildContext context, CardioSession cardio) {
    return [
      Expanded(
        child: _buildStat(
          context,
          Icons.timer,
          '${cardio.duration.inMinutes}',
          'Minutes',
        ),
      ),
      Container(
        width: 1,
        height: 40,
        color: AppTheme.surfaceLight,
      ),
      Expanded(
        child: _buildStat(
          context,
          Icons.straighten,
          cardio.distanceKm?.toStringAsFixed(1) ?? '---',
          'km',
        ),
      ),
      Container(
        width: 1,
        height: 40,
        color: AppTheme.surfaceLight,
      ),
      Expanded(
        child: _buildStat(
          context,
          Icons.local_fire_department,
          cardio.caloriesBurned?.toString() ?? '---',
          'Calories',
        ),
      ),
    ];
  }

  List<Widget> _buildWorkoutStats(BuildContext context, Workout workout) {
    return [
      Expanded(
        child: _buildStat(
          context,
          Icons.format_list_numbered,
          '${workout.exercises.length}',
          'Exercises',
        ),
      ),
      Container(
        width: 1,
        height: 40,
        color: AppTheme.surfaceLight,
      ),
      Expanded(
        child: _buildStat(
          context,
          Icons.scale,
          '${workout.totalVolume.toStringAsFixed(0)}',
          'kg Volume',
        ),
      ),
      Container(
        width: 1,
        height: 40,
        color: AppTheme.surfaceLight,
      ),
      Expanded(
        child: _buildStat(
          context,
          Icons.timer,
          '${workout.duration.inMinutes}',
          'Minutes',
        ),
      ),
    ];
  }

  Widget _buildStat(BuildContext context, IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppTheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final workoutDate = DateTime(date.year, date.month, date.day);

    if (workoutDate == today) {
      return 'Today at ${_formatTime(date)}';
    } else if (workoutDate == yesterday) {
      return 'Yesterday at ${_formatTime(date)}';
    } else {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}

// Progress Tab
class _ProgressTab extends StatefulWidget {
  const _ProgressTab();

  @override
  State<_ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<_ProgressTab> {
  final _weightController = TextEditingController();
  
  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final workoutProvider = context.watch<WorkoutProvider>();
    final profile = userProvider.userProfile;
    
    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Progress',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 24),
          
          // Weight Progress Card
          _buildWeightCard(profile),
          const SizedBox(height: 16),
          
          // Log Weight Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showWeightEntryDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Log Weight'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Weight Trend Chart
          WeightChart(chartKey: ValueKey(DateTime.now().millisecondsSinceEpoch)),
          const SizedBox(height: 24),
          
          // Weight Entry History
          Text(
            'Weight History',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<WeightEntry>>(
            future: DatabaseHelper.instance.getWeightEntries(limit: 30),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'No weight entries yet',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                );
              }
              
              final entries = snapshot.data!;
              entries.sort((a, b) => b.date.compareTo(a.date)); // Recent first
              
              // Deduplicate by date (keep latest entry per day)
              final Map<String, WeightEntry> uniqueByDate = {};
              for (final entry in entries) {
                final dateKey = DateFormat('yyyy-MM-dd').format(entry.date);
                if (!uniqueByDate.containsKey(dateKey)) {
                  uniqueByDate[dateKey] = entry;
                }
              }
              final uniqueEntries = uniqueByDate.values.toList();
              uniqueEntries.sort((a, b) => b.date.compareTo(a.date));
              
              return Column(
                children: uniqueEntries.map((entry) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16, color: AppTheme.textMuted),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('MMM d, y').format(entry.date),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            '${entry.weight.toStringAsFixed(1)} kg',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(Icons.delete_outline, size: 18, color: AppTheme.error.withOpacity(0.7)),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              await DatabaseHelper.instance.deleteWeightEntry(entry.id);
                              setState(() {}); // Refresh
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                )).toList(),
              );
            },
          ),
          
        ],
      ),
    );
  }

  Future<void> _showWeightEntryDialog(BuildContext context) async {
    final weightController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log Weight Entry'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  hintText: '75.5',
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(DateFormat('MMM d, y').format(selectedDate)),
                trailing: const Icon(Icons.edit),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => selectedDate = picked);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Feeling good today',
                  prefixIcon: Icon(Icons.note),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (weightController.text.isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    
    if (result == true && weightController.text.isNotEmpty && context.mounted) {
      final weight = double.tryParse(weightController.text);
      if (weight != null) {
        final entry = WeightEntry(
          id: const Uuid().v4(),
          date: selectedDate,
          weight: weight,
          notes: notesController.text.isNotEmpty ? notesController.text : null,
        );
        
        await DatabaseHelper.instance.saveWeightEntry(entry);
        
        // Always sync the profile's current weight with the latest entry in the DB
        // We use the 'entry.weight' we just created for an immediate optimistic update
        // (Assuming logging for today/now is the most common use case)
        final userProvider = context.read<UserProvider>();
        await userProvider.updateCurrentWeight(entry.weight);
        
        // Refresh the weight chart
        if (mounted) {
          setState(() {
            // Force chart rebuild with new key
          });
        }
      }
    }
    
    weightController.dispose();
    notesController.dispose();
  }

  Widget _buildWeightCard(UserProfile profile) {
    final currentWeight = profile.currentWeight ?? profile.weight;
    final goalWeight = profile.goalWeight;
    
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monitor_weight_outlined, color: AppTheme.primary),
              const SizedBox(width: 12),
              Text(
                'Body Weight',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Current vs Goal
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${currentWeight.toStringAsFixed(1)} kg',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (goalWeight != null) ...[
                Container(
                  height: 40,
                  width: 1,
                  color: AppTheme.surfaceLight,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Goal',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${goalWeight.toStringAsFixed(1)} kg',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppTheme.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Remaining',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(currentWeight - goalWeight).abs().toStringAsFixed(1)} kg',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceStats(List<Workout> workouts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance Trends',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        
        // Combined Performance Graph
        PerformanceChart(workouts: workouts),
        const SizedBox(height: 16),
        
        // Recovery stat card (kept)
        _buildStatCard(
          icon: Icons.bedtime,
          title: 'Recovery',
          value: _calculateRecovery(workouts),
          subtitle: 'Rest days per week',
          color: AppTheme.success,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _calculateStrengthGain(List<Workout> workouts) {
    if (workouts.length < 2) return 'N/A';
    
    final now = DateTime.now();
    final fourWeeksAgo = now.subtract(const Duration(days: 28));
    final twoWeeksAgo = now.subtract(const Duration(days: 14));
    
    final recentVolume = workouts
        .where((w) => w.date.isAfter(twoWeeksAgo))
        .fold(0.0, (sum, w) => sum + w.totalVolume);
    
    final oldVolume = workouts
        .where((w) => w.date.isAfter(fourWeeksAgo) && w.date.isBefore(twoWeeksAgo))
        .fold(0.0, (sum, w) => sum + w.totalVolume);
    
    if (oldVolume == 0) return 'N/A';
    
    final percentChange = ((recentVolume - oldVolume) / oldVolume * 100);
    return '${percentChange >= 0 ? '+' : ''}${percentChange.toStringAsFixed(1)}%';
  }

  String _calculateEndurance(List<Workout> workouts) {
    if (workouts.isEmpty) return 'N/A';
    
    final avgMinutes = workouts.fold(0, (sum, w) => sum + w.duration.inMinutes) / workouts.length;
    return '${avgMinutes.toStringAsFixed(0)} min';
  }

  String _calculateRecovery(List<Workout> workouts) {
    if (workouts.isEmpty) return 'N/A';
    
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final workoutsThisWeek = workouts.where((w) => w.date.isAfter(weekAgo)).length;
    
    final restDays = 7 - workoutsThisWeek;
    return '$restDays days';
  }
}


// Profile Tab
class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final user = userProvider.userProfile;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 50,
            backgroundColor: AppTheme.primary,
            child: Text(
              user?.name.substring(0, 1).toUpperCase() ?? 'U',
              style: const TextStyle(fontSize: 36, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            user?.name ?? 'User',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (AuthService.instance.currentUser?.email != null) ...[
            const SizedBox(height: 4),
            Text(
              AuthService.instance.currentUser!.email!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 32),
          GlassCard(
            child: Column(
              children: [
                _buildProfileRow(context, 'Height', '${user?.height.toStringAsFixed(0)} cm'),
                const Divider(color: AppTheme.surfaceLight),
                _buildProfileRow(context, 'Weight', '${user?.weight.toStringAsFixed(1)} kg'),
                const Divider(color: AppTheme.surfaceLight),
                _buildProfileRow(
                  context, 
                  'Goal Weight', 
                  '${user?.goalWeight?.toStringAsFixed(1) ?? "--"} kg',
                  isEditable: true,
                  onTap: () => _showEditGoalWeightDialog(context, userProvider),
                ),
                const Divider(color: AppTheme.surfaceLight),
                _buildProfileRow(
                  context,
                  'Weekly Target',
                  _getWeeklyRateLabel(user?.weeklyWeightChangeRate ?? 0.5),
                  isEditable: true,
                  onTap: () => _showEditWeeklyRateDialog(context, userProvider),
                ),
                const Divider(color: AppTheme.surfaceLight),
                _buildProfileRow(context, 'Training Type', user?.physiqueGoal.name ?? '-'),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Logout Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
                
                if (confirm == true && context.mounted) {
                  await AuthService.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacementNamed('/');
                  }
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.withOpacity(0.2),
                foregroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(
    BuildContext context, 
    String label, 
    String value, {
    bool isEditable = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(width: 16),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      value, 
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isEditable ? AppTheme.primary : null,
                        fontWeight: isEditable ? FontWeight.bold : null,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isEditable) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.edit, size: 16, color: AppTheme.primary),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditGoalWeightDialog(BuildContext context, UserProvider userProvider) async {
    final controller = TextEditingController(
      text: userProvider.userProfile?.goalWeight?.toString() ?? '',
    );
    
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Goal Weight'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Goal Weight (kg)',
            suffixText: 'kg',
            prefixIcon: Icon(Icons.flag_outlined),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(controller.text);
              if (val != null && val > 0) {
                Navigator.pop(context, val);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null) {
      final user = userProvider.userProfile;
      if (user != null) {
        await userProvider.saveUserProfile(
          name: user.name,
          gender: user.gender,
          height: user.height,
          weight: user.weight,
          currentWeight: user.currentWeight,
          goalWeight: result, // Update goal weight
          experienceLevel: user.experienceLevel,
          trainingStyle: user.trainingStyle,
          physiqueGoal: user.physiqueGoal,
          focusAreas: user.focusAreas,
          customFocusAreas: user.customFocusAreas,
          trainingDaysPerWeek: user.trainingDaysPerWeek,
          trackCardio: user.trackCardio,
          trackSleep: user.trackSleep,
          trackSteps: user.trackSteps,
          connectedWatch: user.connectedWatch,
        );
      }
    }
  }
  Future<void> _showEditWeeklyRateDialog(BuildContext context, UserProvider userProvider) async {
    final current = userProvider.userProfile?.weeklyWeightChangeRate ?? 0.5;
    
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Weekly Weight Target'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<double>(
              title: const Text('0.25 kg/week'),
              subtitle: const Text('Steady - Sustainable long-term'),
              value: 0.25,
              groupValue: current,
              onChanged: (val) => Navigator.pop(context, val),
            ),
            RadioListTile<double>(
              title: const Text('0.5 kg/week'),
              subtitle: const Text('Moderate - Balanced approach'),
              value: 0.5,
              groupValue: current,
              onChanged: (val) => Navigator.pop(context, val),
            ),
            RadioListTile<double>(
              title: const Text('1.0 kg/week'),
              subtitle: const Text('Aggressive - Faster results'),
              value: 1.0,
              groupValue: current,
              onChanged: (val) => Navigator.pop(context, val),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      final user = userProvider.userProfile;
      if (user != null) {
        await userProvider.saveUserProfile(
          name: user.name,
          gender: user.gender,
          height: user.height,
          weight: user.weight,
          currentWeight: user.currentWeight,
          goalWeight: user.goalWeight,
          weeklyWeightChangeRate: result, // NEW
          experienceLevel: user.experienceLevel,
          trainingStyle: user.trainingStyle,
          physiqueGoal: user.physiqueGoal,
          focusAreas: user.focusAreas,
          customFocusAreas: user.customFocusAreas,
          trainingDaysPerWeek: user.trainingDaysPerWeek,
          trackCardio: user.trackCardio,
          trackSleep: user.trackSleep,
          trackSteps: user.trackSteps,
          connectedWatch: user.connectedWatch,
        );
      }
    }
  }

  String _getWeeklyRateLabel(double rate) {
    return '${rate.toStringAsFixed(2)} kg/week';
  }
}
