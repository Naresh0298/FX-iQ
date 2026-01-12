import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../providers/workout_provider.dart';

class WorkoutDetailsScreen extends StatefulWidget {
  final Workout workout;

  const WorkoutDetailsScreen({super.key, required this.workout});

  @override
  State<WorkoutDetailsScreen> createState() => _WorkoutDetailsScreenState();
}

class _WorkoutDetailsScreenState extends State<WorkoutDetailsScreen> {
  Map<String, double> _previousVolumes = {};
  bool _isLoading = true;
  bool _isEditMode = false;
  late Workout _workout;

  @override
  void initState() {
    super.initState();
    _workout = widget.workout;
    _loadComparisonData();
  }

  Future<void> _loadComparisonData() async {
    final provider = context.read<WorkoutProvider>();
    final Map<String, double> prevVolumes = {};

    for (final exercise in _workout.exercises) {
      final lastVolume = await provider.getPreviousVolume(exercise.exercise.id, _workout.date);
      if (lastVolume != null) {
        prevVolumes[exercise.id] = lastVolume;
      }
    }

    if (mounted) {
      setState(() {
        _previousVolumes = prevVolumes;
        _isLoading = false;
      });
    }
  }

  void _toggleEditMode() {
    setState(() {
      _isEditMode = !_isEditMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_workout.name),
            Text(
              DateFormat('MMM d, y • h:mm a').format(_workout.date),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textMuted),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        actions: [
          // Edit/Done toggle button
          IconButton(
            icon: Icon(
              _isEditMode ? Icons.check : Icons.edit_outlined,
              color: _isEditMode ? AppTheme.success : AppTheme.primary,
            ),
            onPressed: _toggleEditMode,
            tooltip: _isEditMode ? 'Done Editing' : 'Edit Workout',
          ),
          // Delete button
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.error),
            onPressed: () => _showDeleteDialog(context),
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isEditMode) _buildEditNameCard(),
                  if (!_isEditMode) _buildSummaryCard(),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Exercises',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (_isEditMode)
                        Text(
                          'Tap set to edit • Swipe to delete',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ..._workout.exercises.map((e) => _buildExerciseCard(e)),
                ],
              ),
            ),
    );
  }

  Widget _buildEditNameCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Workout Name',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: _workout.name,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onFieldSubmitted: (value) async {
              if (value.isNotEmpty && value != _workout.name) {
                final provider = context.read<WorkoutProvider>();
                final updated = await provider.updateSavedWorkout(
                  workoutId: _workout.id,
                  name: value,
                );
                if (updated != null && mounted) {
                  setState(() => _workout = updated);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalVolume = _workout.totalVolume;
    final duration = _workout.duration;

    return GlassCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStat('Volume', '${totalVolume.toStringAsFixed(0)} kg', Icons.format_list_numbered),
          Container(width: 1, height: 40, color: AppTheme.surfaceLight),
          _buildStat('Duration', '${duration.inMinutes} min', Icons.timer),
          Container(width: 1, height: 40, color: AppTheme.surfaceLight),
          _buildStat('Exercises', '${_workout.exercises.length}', Icons.fitness_center),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
      ],
    );
  }

  Widget _buildExerciseCard(WorkoutExercise exercise) {
    final volume = exercise.volumeLoad;
    final previousVolume = _previousVolumes[exercise.id];
    
    double? percentageChange;
    if (previousVolume != null && previousVolume > 0) {
      percentageChange = ((volume - previousVolume) / previousVolume) * 100;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    exercise.exercise.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (percentageChange != null && !_isEditMode)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: percentageChange >= 0 
                          ? AppTheme.success.withValues(alpha: 0.2) 
                          : AppTheme.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          percentageChange >= 0 ? Icons.trending_up : Icons.trending_down,
                          size: 14,
                          color: percentageChange >= 0 ? AppTheme.success : AppTheme.error,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${percentageChange.abs().toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: percentageChange >= 0 ? AppTheme.success : AppTheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ...exercise.sets.map((set) => _isEditMode 
                ? _buildEditableSetRow(set, exercise.id)
                : _buildSetRow(set)),
            if (_isEditMode) ...[
              const SizedBox(height: 8),
              _buildAddSetButton(exercise),
            ],
            const Divider(color: AppTheme.surfaceLight),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Volume',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textMuted),
                ),
                Text(
                  '${volume.toStringAsFixed(1)} kg',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetRow(ExerciseSet set) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${set.setNumber}',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              set.isBodyWeight 
                  ? '${set.reps} reps (BW)' 
                  : '${set.weight} kg x ${set.reps} reps',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          if (set.rpe != null)
            Text(
              'RPE ${set.rpe}',
              style: const TextStyle(color: AppTheme.accent, fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _buildEditableSetRow(ExerciseSet set, String workoutExerciseId) {
    return Dismissible(
      key: Key(set.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.delete, color: AppTheme.error),
      ),
      onDismissed: (_) async {
        final provider = context.read<WorkoutProvider>();
        final updated = await provider.deleteSavedSet(
          workoutId: _workout.id,
          workoutExerciseId: workoutExerciseId,
          setId: set.id,
        );
        if (updated != null && mounted) {
          setState(() => _workout = updated);
        }
      },
      child: InkWell(
        onTap: () => _showEditSetDialog(set, workoutExerciseId),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '${set.setNumber}',
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
              ),
              Expanded(
                child: Text(
                  set.isBodyWeight 
                      ? '${set.reps} reps (BW)' 
                      : '${set.weight} kg x ${set.reps} reps',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              if (set.rpe != null)
                Text(
                  'RPE ${set.rpe}',
                  style: const TextStyle(color: AppTheme.accent, fontSize: 12),
                ),
              const SizedBox(width: 8),
              const Icon(Icons.edit, size: 16, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddSetButton(WorkoutExercise exercise) {
    return InkWell(
      onTap: () => _showAddSetDialog(exercise),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: AppTheme.primary, size: 18),
            SizedBox(width: 8),
            Text(
              'Add Set',
              style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditSetDialog(ExerciseSet set, String workoutExerciseId) async {
    final weightController = TextEditingController(text: set.weight.toString());
    final repsController = TextEditingController(text: set.reps.toString());
    int? rpe = set.rpe;
    bool isBodyWeight = set.isBodyWeight;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: Text('Edit Set ${set.setNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bodyweight toggle
              Row(
                children: [
                  Checkbox(
                    value: isBodyWeight,
                    onChanged: (v) => setDialogState(() => isBodyWeight = v ?? false),
                    activeColor: AppTheme.primary,
                  ),
                  const Text('Bodyweight', style: TextStyle(color: Colors.white)),
                ],
              ),
              const SizedBox(height: 12),
              // Weight input
              if (!isBodyWeight)
                TextField(
                  controller: weightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Weight (kg)',
                    filled: true,
                    fillColor: AppTheme.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              const SizedBox(height: 12),
              // Reps input
              TextField(
                controller: repsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Reps',
                  filled: true,
                  fillColor: AppTheme.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              // RPE selector
              Row(
                children: [
                  const Text('RPE: ', style: TextStyle(color: AppTheme.textMuted)),
                  const SizedBox(width: 8),
                  DropdownButton<int?>(
                    value: rpe,
                    dropdownColor: AppTheme.surface,
                    hint: const Text('None', style: TextStyle(color: AppTheme.textMuted)),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('None')),
                      ...List.generate(10, (i) => i + 1).map(
                        (v) => DropdownMenuItem(value: v, child: Text('$v')),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => rpe = v),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final weight = isBodyWeight ? 0.0 : (double.tryParse(weightController.text) ?? 0);
                final reps = int.tryParse(repsController.text) ?? 0;
                
                if (reps > 0) {
                  final updatedSet = ExerciseSet(
                    id: set.id,
                    workoutExerciseId: set.workoutExerciseId,
                    setNumber: set.setNumber,
                    weight: weight,
                    reps: reps,
                    rpe: rpe,
                    isWarmup: set.isWarmup,
                    isBodyWeight: isBodyWeight,
                  );

                  final provider = context.read<WorkoutProvider>();
                  final updated = await provider.updateSavedSet(
                    workoutId: _workout.id,
                    workoutExerciseId: workoutExerciseId,
                    updatedSet: updatedSet,
                  );
                  
                  if (updated != null && mounted) {
                    setState(() => _workout = updated);
                  }
                  if (mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddSetDialog(WorkoutExercise exercise) async {
    final weightController = TextEditingController();
    final repsController = TextEditingController();
    int? rpe;
    bool isBodyWeight = false;

    // Pre-fill with last set values if available
    if (exercise.sets.isNotEmpty) {
      final lastSet = exercise.sets.last;
      weightController.text = lastSet.weight.toString();
      repsController.text = lastSet.reps.toString();
      rpe = lastSet.rpe;
      isBodyWeight = lastSet.isBodyWeight;
    }

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Add New Set'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bodyweight toggle
              Row(
                children: [
                  Checkbox(
                    value: isBodyWeight,
                    onChanged: (v) => setDialogState(() => isBodyWeight = v ?? false),
                    activeColor: AppTheme.primary,
                  ),
                  const Text('Bodyweight', style: TextStyle(color: Colors.white)),
                ],
              ),
              const SizedBox(height: 12),
              // Weight input
              if (!isBodyWeight)
                TextField(
                  controller: weightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Weight (kg)',
                    filled: true,
                    fillColor: AppTheme.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              const SizedBox(height: 12),
              // Reps input
              TextField(
                controller: repsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Reps',
                  filled: true,
                  fillColor: AppTheme.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              // RPE selector
              Row(
                children: [
                  const Text('RPE: ', style: TextStyle(color: AppTheme.textMuted)),
                  const SizedBox(width: 8),
                  DropdownButton<int?>(
                    value: rpe,
                    dropdownColor: AppTheme.surface,
                    hint: const Text('None', style: TextStyle(color: AppTheme.textMuted)),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('None')),
                      ...List.generate(10, (i) => i + 1).map(
                        (v) => DropdownMenuItem(value: v, child: Text('$v')),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => rpe = v),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final weight = isBodyWeight ? 0.0 : (double.tryParse(weightController.text) ?? 0);
                final reps = int.tryParse(repsController.text) ?? 0;
                
                if (reps > 0) {
                  final provider = context.read<WorkoutProvider>();
                  final updated = await provider.addSavedSet(
                    workoutId: _workout.id,
                    workoutExerciseId: exercise.id,
                    weight: weight,
                    reps: reps,
                    rpe: rpe,
                    isBodyWeight: isBodyWeight,
                  );
                  
                  if (updated != null && mounted) {
                    setState(() => _workout = updated);
                  }
                  if (mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Workout'),
        content: Text('Are you sure you want to delete "${_workout.name}"? This action cannot be undone.'),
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
    
    if (shouldDelete == true && mounted) {
      final provider = Provider.of<WorkoutProvider>(context, listen: false);
      await provider.deleteWorkout(_workout.id);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }
}
