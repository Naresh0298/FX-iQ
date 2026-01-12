import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../../../core/algorithms/progressive_overload.dart';
import '../providers/workout_provider.dart';
import '../widgets/ai_suggestion_card.dart';
import '../../../core/services/gemini_service.dart';
import '../../auth/providers/user_provider.dart';
import 'exercise_picker_screen.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final Map<String, TextEditingController> _weightControllers = {};
  final Map<String, TextEditingController> _repsControllers = {};
  final Map<String, int?> _rpeValues = {};
  final Map<String, bool> _isBodyWeightValues = {};
  
  bool _isEditingName = false;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final workout = context.read<WorkoutProvider>().activeWorkout;
    _nameController = TextEditingController(text: workout?.name ?? 'Workout');
  }

  @override
  void dispose() {
    for (final controller in _weightControllers.values) {
      controller.dispose();
    }
    for (final controller in _repsControllers.values) {
      controller.dispose();
    }
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workout = context.watch<WorkoutProvider>().activeWorkout;
    
    if (workout == null) {
      return const Scaffold(
        body: Center(child: Text('No active workout')),
      );
    }

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1020), AppTheme.background],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(context, workout),
              Expanded(
                child: workout.exercises.isEmpty
                    ? _buildEmptyState(context)
                    : _buildExerciseList(context, workout),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: SizedBox(
          width: double.infinity,
          child: FloatingActionButton.extended(
            onPressed: () => _finishWorkout(context),
            backgroundColor: AppTheme.success,
            elevation: 8,
            highlightElevation: 12,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            label: Text(
              'Finish Workout',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black, // contrast for neon green
              ),
            ),
            icon: const Icon(Icons.check, color: Colors.black),
          ),
        ),
      ),
    );
  }

  // ... (Header and EmptyState skipped for brevity in replacement if possible, but replace_block needs contiguous)
  // Wait, I can't replace the whole build and keep the rest easily without large context.
  // I will target the build method specifically.


  Widget _buildHeader(BuildContext context, Workout workout) {
    final duration = DateTime.now().difference(workout.date);
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: AppTheme.textSecondary),
            onPressed: () => _showCancelDialog(context),
          ),
          Expanded(
            child: Column(
              children: [
                if (_isEditingName)
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                    onSubmitted: (value) {
                      context.read<WorkoutProvider>().updateWorkoutTitle(value);
                      setState(() => _isEditingName = false);
                    },
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Workout Name',
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      _nameController.text = workout.name;
                      setState(() => _isEditingName = true);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            workout.name,
                            style: Theme.of(context).textTheme.titleLarge,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.edit, size: 16, color: AppTheme.textMuted),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, color: AppTheme.primary),
            onPressed: () => _addExercise(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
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
            'No exercises yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: () => _addExercise(context),
            icon: const Icon(Icons.add),
            label: const Text('Add Exercise'),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseList(BuildContext context, Workout workout) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: workout.exercises.length + 1,
      itemBuilder: (context, index) {
        if (index == workout.exercises.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: OutlinedButton.icon(
              onPressed: () => _addExercise(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Exercise'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                side: BorderSide(color: AppTheme.primary.withValues(alpha: 0.5)),
              ),
            ),
          );
        }
        
        return _buildExerciseCard(context, workout.exercises[index]);
      },
    );
  }
  Widget _buildExerciseCard(BuildContext context, WorkoutExercise workoutExercise) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workoutExercise.exercise.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      workoutExercise.exercise.primaryMuscle.displayName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.swap_horiz, color: AppTheme.textMuted),
                onPressed: () {
                  // TODO: Show substitution options
                },
                tooltip: 'Swap Exercise',
              ),
              IconButton(
                icon: const Icon(Icons.auto_awesome, color: AppTheme.accent),
                onPressed: () => _showFormTip(
                  context, 
                  workoutExercise.exercise.name,
                  context.read<UserProvider>().userProfile?.physiqueGoal,
                ),
                tooltip: 'AI Coach Tip',
              ),
            ],
          ),

          const SizedBox(height: 16),
          
          // Progressive overload suggestion
          FutureBuilder<ProgressionSuggestion>(
            future: context.read<WorkoutProvider>().getProgressionSuggestion(
              workoutExercise.exercise.id, 
              8, // Base target, overridden by engine based on goal
              goal: context.watch<UserProvider>().userProfile?.physiqueGoal,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data != null) {
                // Don't show if just "maintain" with low confidence or no specific weight change
                if (snapshot.data!.type == SuggestionType.maintain && snapshot.data!.confidence < 0.8) {
                  return const SizedBox.shrink();
                }
                
                return AISuggestionCard(
                  suggestion: snapshot.data!,
                  onApply: () => _applySuggestion(workoutExercise.id, snapshot.data!),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // Set headers
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const SizedBox(width: 30),
                Expanded(
                  flex: 2,
                  child: Text('Weight (kg)', style: Theme.of(context).textTheme.bodySmall),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Reps', style: Theme.of(context).textTheme.bodySmall),
                ),
                const SizedBox(width: 50, child: Text('RPE')),
                const SizedBox(width: 40),
              ],
            ),
          ),
          
          // Existing sets
          ...workoutExercise.sets.map((set) => _buildSetRow(context, set, workoutExercise.id)),
          
          // Add set button
          const SizedBox(height: 8),
          _buildAddSetRow(context, workoutExercise),
        ],
      ),
    );
  }

  Widget _buildSetRow(BuildContext context, ExerciseSet set, String workoutExerciseId) {
    return Dismissible(
      key: Key(set.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
         context.read<WorkoutProvider>().removeSet(workoutExerciseId, set.id);
      },
      background: Container(color: AppTheme.error, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), child: const Icon(Icons.delete, color: Colors.white)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${set.setNumber}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: set.isWarmup ? AppTheme.textMuted : AppTheme.primary,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                set.isBodyWeight ? 'Body Weight' : set.weight.toStringAsFixed(1),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: set.isBodyWeight ? AppTheme.accent : Colors.white,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${set.reps}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            SizedBox(
              width: 50,
              child: Text(
                set.rpe != null ? '${set.rpe}' : '-',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: _getRpeColor(set.rpe),
                ),
              ),
            ),
            const SizedBox(
              width: 40,
              child: Icon(Icons.check_circle, color: AppTheme.success, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddSetRow(BuildContext context, WorkoutExercise workoutExercise) {
    final key = workoutExercise.id;
    _weightControllers.putIfAbsent(key, () => TextEditingController());
    _repsControllers.putIfAbsent(key, () => TextEditingController());
    _rpeValues.putIfAbsent(key, () => null);
    _isBodyWeightValues.putIfAbsent(key, () => false);

    final isBW = _isBodyWeightValues[key] ?? false;

    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${workoutExercise.sets.length + 1}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textMuted,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _weightControllers[key],
                keyboardType: TextInputType.number,
                enabled: !isBW,
                decoration: InputDecoration(
                  hintText: isBW ? 'BW' : '0',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  fillColor: isBW ? AppTheme.surfaceLight : null,
                  filled: isBW,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _repsControllers[key],
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: '0',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 50,
              child: DropdownButton<int>(
                value: _rpeValues[key],
                hint: const Text('-'),
                isExpanded: true,
                underline: const SizedBox(),
                items: List.generate(5, (i) => i + 6).map((rpe) {
                  return DropdownMenuItem(
                    value: rpe,
                    child: Text('$rpe'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _rpeValues[key] = value);
                },
              ),
            ),
            SizedBox(
              width: 40,
              child: IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.success),
                onPressed: () => _addSet(context, workoutExercise),
              ),
            ),
          ],
        ),
        // Toolbar: Bodyweight toggle & Copy button
        Row(
          children: [
            const SizedBox(width: 30),
            InkWell(
              onTap: () {
                setState(() {
                  _isBodyWeightValues[key] = !isBW;
                });
              },
              child: Row(
                children: [
                  Checkbox(
                    value: isBW,
                    onChanged: (val) {
                      setState(() {
                        _isBodyWeightValues[key] = val ?? false;
                      });
                    },
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  const Text('Body Weight', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ],
              ),
            ),
            const Spacer(),
            if (workoutExercise.sets.isNotEmpty)
              TextButton.icon(
                onPressed: () => _copyPreviousSet(workoutExercise),
                icon: const Icon(Icons.copy, size: 14),
                label: const Text('Copy Prev', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            const SizedBox(width: 40), // Align with add button
          ],
        ),
      ],
    );
  }



  Color _getRpeColor(int? rpe) {
    if (rpe == null) return AppTheme.textMuted;
    if (rpe <= 6) return AppTheme.success;
    if (rpe <= 8) return AppTheme.warning;
    return AppTheme.error;
  }

  void _addExercise(BuildContext context) async {
    final exercise = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(builder: (_) => const ExercisePickerScreen()),
    );
    
    if (exercise != null && mounted) {
      context.read<WorkoutProvider>().addExercise(exercise);
    }
  }

  void _addSet(BuildContext context, WorkoutExercise workoutExercise) {
    final key = workoutExercise.id;
    final isBW = _isBodyWeightValues[key] ?? false;
    final weight = isBW ? 0.0 : (double.tryParse(_weightControllers[key]?.text ?? '') ?? 0);
    final reps = int.tryParse(_repsControllers[key]?.text ?? '') ?? 0;
    final rpe = _rpeValues[key];

    // Allow weight 0 if bodyweight, otherwise require weight > 0
    if ((isBW || weight > 0) && reps > 0) {
      context.read<WorkoutProvider>().addSet(
        workoutExerciseId: workoutExercise.id,
        weight: weight,
        reps: reps,
        rpe: rpe,
        isBodyWeight: isBW,
      );
      
      // Clear inputs? Or keep them for easy rapid entry?
      // Usually clear is better to indicate "added"
      // But clearing annoying if doing same sets.
      // Let's clear
      // _weightControllers[key]?.clear(); 
      // _repsControllers[key]?.clear();
      // KEEPING IT: Better UX for multiple sets of same weight
      // Just reset RPE?
      setState(() => _rpeValues[key] = null);
    }
  }

  void _copyPreviousSet(WorkoutExercise workoutExercise) {
    if (workoutExercise.sets.isEmpty) return;
    
    final lastSet = workoutExercise.sets.last;
    final key = workoutExercise.id;
    
    setState(() {
      _weightControllers[key]?.text = lastSet.weight.toString();
      _repsControllers[key]?.text = lastSet.reps.toString();
      _rpeValues[key] = lastSet.rpe;
      _isBodyWeightValues[key] = lastSet.isBodyWeight;
    });
  }

  void _applySuggestion(String workoutExerciseId, ProgressionSuggestion suggestion) {
    setState(() {
      if (suggestion.suggestedWeight != null) {
        _weightControllers[workoutExerciseId]?.text = suggestion.suggestedWeight!.toString();
      }
      if (suggestion.suggestedReps != null) {
        _repsControllers[workoutExerciseId]?.text = suggestion.suggestedReps!.toString();
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Suggestion applied! Values updated.'),
        backgroundColor: AppTheme.success,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _finishWorkout(BuildContext context) async {
    await context.read<WorkoutProvider>().finishWorkout();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Cancel Workout?'),
        content: const Text('Your progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Going'),
          ),
          TextButton(
            onPressed: () {
              context.read<WorkoutProvider>().cancelWorkout();
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close workout screen
            },
            child: const Text('Cancel', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }

  void _showFormTip(BuildContext context, String exerciseName, PhysiqueGoal? goal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppTheme.accent),
            const SizedBox(width: 8),
            Expanded(child: Text('$exerciseName Coach', style: const TextStyle(fontSize: 18))),
          ],
        ),
        content: FutureBuilder<String?>(
          future: GeminiService().getExerciseTip(exerciseName, goal: goal),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 60,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppTheme.accent),
                      SizedBox(height: 8),
                      Text('Asking Coach...', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    ],
                  ),
                ),
              );
            }
            if (snapshot.hasError) {
               return SelectableText(
                 'Coach Error: ${snapshot.error}',
                 style: const TextStyle(color: AppTheme.error, fontSize: 13),
               );
            }
            if (!snapshot.hasData || snapshot.data == null) {
               return const Text('Coach returned no data.');
            }
            return Text(
              snapshot.data!,
              style: const TextStyle(fontSize: 16, height: 1.5, fontStyle: FontStyle.italic),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
