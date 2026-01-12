import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../../exercises/providers/exercise_provider.dart';

class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({super.key});

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  String _searchQuery = '';
  MuscleGroup? _selectedMuscle;

  @override
  Widget build(BuildContext context) {
    final exerciseProvider = context.watch<ExerciseProvider>();
    
    List<Exercise> exercises = exerciseProvider.exercises;
    
    if (_selectedMuscle != null) {
      exercises = exerciseProvider.getByMuscle(_selectedMuscle!);
    }
    
    if (_searchQuery.isNotEmpty) {
      exercises = exerciseProvider.search(_searchQuery);
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1020), AppTheme.background],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              _buildSearchBar(context),
              _buildMuscleFilter(context),
              Expanded(
                child: _buildExerciseList(context, exercises),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCustomExerciseDialog(context),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add),
        label: const Text('Create New'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppTheme.textSecondary),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              'Select Exercise',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48), // Balance back button
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: const InputDecoration(
          hintText: 'Search exercises...',
          prefixIcon: Icon(Icons.search, color: AppTheme.textMuted),
        ),
      ),
    );
  }

  Widget _buildMuscleFilter(BuildContext context) {
    final muscles = [
      MuscleGroup.chest,
      MuscleGroup.back,
      MuscleGroup.lateralDelts,
      MuscleGroup.biceps,
      MuscleGroup.triceps,
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
    ];

    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: const Text('All'),
              selected: _selectedMuscle == null,
              onSelected: (_) => setState(() => _selectedMuscle = null),
              selectedColor: AppTheme.primary.withOpacity(0.2),
            ),
          ),
          ...muscles.map((muscle) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(muscle.displayName),
              selected: _selectedMuscle == muscle,
              onSelected: (_) => setState(() => _selectedMuscle = muscle),
              selectedColor: AppTheme.primary.withOpacity(0.2),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildExerciseList(BuildContext context, List<Exercise> exercises) {
    if (exercises.isEmpty) {
      return const Center(
        child: Text('No exercises found', style: TextStyle(color: AppTheme.textMuted)),
      );
    }

    // Group by muscle
    final grouped = <MuscleGroup, List<Exercise>>{};
    for (final exercise in exercises) {
      grouped.putIfAbsent(exercise.primaryMuscle, () => []);
      grouped[exercise.primaryMuscle]!.add(exercise);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        final muscle = grouped.keys.elementAt(index);
        final muscleExercises = grouped[muscle]!;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                muscle.displayName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.primary,
                ),
              ),
            ),
            ...muscleExercises.map((exercise) => _buildExerciseTile(context, exercise)),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _buildExerciseTile(BuildContext context, Exercise exercise) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        onTap: () => Navigator.pop(context, exercise),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getEquipmentIcon(exercise.equipment),
                color: AppTheme.textMuted,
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
                          exercise.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (exercise.isCustom) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.person, size: 14, color: AppTheme.accent),
                      ],
                    ],
                  ),
                  Text(
                    exercise.equipment.name.toUpperCase(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.add_circle_outline, color: AppTheme.primary),
          ],
        ),
      ),
    );
  }

  IconData _getEquipmentIcon(EquipmentType equipment) {
    switch (equipment) {
      case EquipmentType.barbell:
        return Icons.fitness_center;
      case EquipmentType.dumbbell:
        return Icons.fitness_center;
      case EquipmentType.cable:
        return Icons.swap_vert;
      case EquipmentType.machine:
        return Icons.settings;
      case EquipmentType.bodyweight:
        return Icons.accessibility_new;
      case EquipmentType.kettlebell:
        return Icons.sports_handball;
      case EquipmentType.bands:
        return Icons.sync_alt;
      case EquipmentType.smithMachine:
        return Icons.grid_4x4;
      case EquipmentType.other:
        return Icons.category;
    }
  }
  
  void _showCustomExerciseDialog(BuildContext context) {
    final nameController = TextEditingController();
    MuscleGroup selectedMuscle = MuscleGroup.chest;
    EquipmentType selectedEquipment = EquipmentType.barbell;
    
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppTheme.surface,
            title: const Text('New Custom Exercise'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Exercise Name',
                      hintText: 'e.g. My Special Press',
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<MuscleGroup>(
                    value: selectedMuscle,
                    decoration: const InputDecoration(labelText: 'Target Muscle'),
                    items: MuscleGroup.values.map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(m.displayName),
                    )).toList(),
                    onChanged: (val) {
                      if(val != null) setDialogState(() => selectedMuscle = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<EquipmentType>(
                    value: selectedEquipment,
                    decoration: const InputDecoration(labelText: 'Equipment'),
                    items: EquipmentType.values.map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(e.name.toUpperCase()),
                    )).toList(),
                    onChanged: (val) {
                      if(val != null) setDialogState(() => selectedEquipment = val);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) return;
                  
                  final newExercise = Exercise(
                    id: const Uuid().v4(),
                    name: nameController.text.trim(),
                    primaryMuscle: selectedMuscle,
                    secondaryMuscles: [],
                    equipment: selectedEquipment,
                    resistanceCurve: ResistanceCurve.flat,
                    isCustom: true,
                  );
                  
                  context.read<ExerciseProvider>().addCustomExercise(newExercise);
                  Navigator.pop(dialogContext); // Close dialog
                  // Note: The screen will update automatically via provider listener
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }
}
