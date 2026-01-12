import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../providers/user_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _goalWeightController = TextEditingController();
  final _customFocusController = TextEditingController();
  
  int _currentStep = 0;
  static const int _totalSteps = 7; // Increased from 6
  
  Gender _gender = Gender.male;
  ExperienceLevel _experienceLevel = ExperienceLevel.intermediate;
  TrainingStyle _trainingStyle = TrainingStyle.weightLifting;
  PhysiqueGoal _physiqueGoal = PhysiqueGoal.mensPhysique;
  double _weeklyWeightChangeRate = 0.5; // NEW: Default to moderate
  final List<MuscleGroup> _focusAreas = [];
  final List<String> _customFocusAreas = [];
  int _trainingDaysPerWeek = 4;
  
  // Health tracking
  bool _trackCardio = false;
  bool _trackSleep = false;
  bool _trackSteps = false;
  WatchBrand? _connectedWatch;

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _goalWeightController.dispose();
    _customFocusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.background,
              Color(0xFF0F1020),
              AppTheme.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildProgressIndicator(),
              Expanded(
                child: _buildCurrentStep(),
              ),
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.fitness_center,
            size: 48,
            color: AppTheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'PhysiqueIQ',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Build Your Perfect Physique',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: List.generate(_totalSteps, (index) {
          final isActive = index <= _currentStep;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: 4,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primary : AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildProfileStep();
      case 1:
        return _buildWeeklyProgressStep(); // NEW Step
      case 2:
        return _buildExperienceStep();
      case 3:
        return _buildTrainingDaysStep();
      case 4:
        return _buildGoalStep();
      case 5:
        return _buildFocusAreasStep();
      case 6:
        return _buildHealthTrackingStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildProfileStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Let\'s Get Started',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Tell us about yourself',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 32),
            _buildTextField(
              controller: _nameController,
              label: 'Your Name',
              hint: 'Enter your name',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 24),
            
            // Gender Selection
            Text('Gender', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildGenderOption(Gender.male, 'Male', Icons.male),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildGenderOption(Gender.female, 'Female', Icons.female),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _heightController,
                    label: 'Height (cm)',
                    hint: '175',
                    icon: Icons.height,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    controller: _weightController,
                    label: 'Current Weight (kg)',
                    hint: '80',
                    icon: Icons.monitor_weight_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _goalWeightController,
              label: 'Goal Weight (kg) - Optional',
              hint: '75',
              icon: Icons.flag_outlined,
              keyboardType: TextInputType.number,
              isOptional: true,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildGenderOption(Gender gender, String label, IconData icon) {
    final isSelected = _gender == gender;
    return GestureDetector(
      onTap: () => setState(() => _gender = gender),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? AppTheme.primary : AppTheme.textMuted, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isOptional = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.textMuted),
          ),
          validator: isOptional ? null : (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter a value';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyProgressStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Progress',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'How fast do you want to reach your goal?',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          
          _buildRateOption(0.25, 'Steady', 'Sustainable, minimal muscle loss'),
          _buildRateOption(0.5, 'Moderate', 'Balanced approach (Recommended)'),
          _buildRateOption(1.0, 'Aggressive', 'Faster results, harder to maintain'),
          
          const SizedBox(height: 24),
          GlassCard(
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppTheme.primary),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'We recommend 0.5kg/week for sustainable results without sacrificing performance.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateOption(double rate, String title, String subtitle) {
    final isSelected = _weeklyWeightChangeRate == rate;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _weeklyWeightChangeRate = rate),
        child: GlassCard(
          isSelected: isSelected,
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                    width: 2,
                  ),
                  color: isSelected ? AppTheme.primary : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$title ($rate kg/week)',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExperienceStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
// ... existing code ...

          Text(
            'Training Experience',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'How long have you been lifting?',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          ...ExperienceLevel.values.map((level) => _buildExperienceOption(level)),
        ],
      ),
    );
  }

  Widget _buildExperienceOption(ExperienceLevel level) {
    final isSelected = _experienceLevel == level;
    final labels = {
      ExperienceLevel.beginner: ('Beginner', 'Less than 1 year'),
      ExperienceLevel.intermediate: ('Intermediate', '1-3 years'),
      ExperienceLevel.advanced: ('Advanced', '3-5 years'),
      ExperienceLevel.elite: ('Elite', '5+ years'),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _experienceLevel = level),
        child: GlassCard(
          isSelected: isSelected,
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                    width: 2,
                  ),
                  color: isSelected ? AppTheme.primary : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels[level]!.$1,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      labels[level]!.$2,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // NEW: Training Days & Type Step
  Widget _buildTrainingDaysStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Training Schedule',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Customize your training approach',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          
          const SizedBox(height: 32),
          Text('Frequency (Days/Week)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          // Day selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(7, (index) {
              final day = index + 1;
              final isSelected = _trainingDaysPerWeek == day;
              return GestureDetector(
                onTap: () => setState(() => _trainingDaysPerWeek = day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primary : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppTheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          
          const SizedBox(height: 32),
          Text('Training Style', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8, 
            runSpacing: 8,
            children: TrainingStyle.values.map((style) {
              final isSelected = _trainingStyle == style;
              return ChoiceChip(
                label: Text(_getTrainingStyleName(style)),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) setState(() => _trainingStyle = style);
                },
                selectedColor: AppTheme.primary,
                backgroundColor: AppTheme.surfaceLight,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 24),
          
          // Recommendation based on selection
          GlassCard(
            child: Row(
              children: [
                Icon(
                  _getTrainingDaysIcon(),
                  color: _getTrainingDaysColor(),
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getTrainingDaysTitle(),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        _getTrainingDaysDescription(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTrainingStyleName(TrainingStyle style) {
    switch (style) {
      case TrainingStyle.weightLifting: return 'Bodybuilding';
      case TrainingStyle.powerlifting: return 'Powerlifting';
      case TrainingStyle.calisthenics: return 'Calisthenics';
      case TrainingStyle.cardioFocused: return 'Cardio/Endurance';
      case TrainingStyle.hybrid: return 'Hybrid';
      case TrainingStyle.yoga: return 'Yoga/Mobility';
    }
  }

  IconData _getTrainingDaysIcon() {
    if (_trainingDaysPerWeek <= 2) return Icons.spa;
    if (_trainingDaysPerWeek <= 4) return Icons.fitness_center;
    if (_trainingDaysPerWeek <= 5) return Icons.local_fire_department;
    return Icons.bolt;
  }

  Color _getTrainingDaysColor() {
    if (_trainingDaysPerWeek <= 2) return AppTheme.success;
    if (_trainingDaysPerWeek <= 4) return AppTheme.primary;
    if (_trainingDaysPerWeek <= 5) return AppTheme.accent;
    return AppTheme.error;
  }

  String _getTrainingDaysTitle() {
    return '${_getTrainingStyleName(_trainingStyle)} Split (${_trainingDaysPerWeek}x/week)';
  }

  String _getTrainingDaysDescription() {
    if (_trainingDaysPerWeek <= 2) return 'Good for maintenance or busy schedules.';
    if (_trainingDaysPerWeek <= 3) return 'Full body workouts recommended.';
    if (_trainingDaysPerWeek == 4) return 'Upper/Lower or Split training works well.';
    if (_trainingDaysPerWeek >= 5) return 'Advanced frequency. Ensure rest days!';
    return 'Consistent effort is key.';
  }

  Widget _buildGoalStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Main Goal',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'What are you striving for?',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          ...PhysiqueGoal.values.map((goal) => _buildGoalOption(goal)),
        ],
      ),
    );
  }

  Widget _buildGoalOption(PhysiqueGoal goal) {
    final isSelected = _physiqueGoal == goal;
    final labels = _getGoalData(goal);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _physiqueGoal = goal),
        child: GlassCard(
          isSelected: isSelected,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? AppTheme.primary.withValues(alpha: 0.2)
                      : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  labels.$3,
                  color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels.$1,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      labels.$2,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
  
  (String, String, IconData) _getGoalData(PhysiqueGoal goal) {
    switch(goal) {
      case PhysiqueGoal.mensPhysique:
        return ('Men\'s Physique', 'Aesthetics, V-taper, 3D shoulders', Icons.sports_gymnastics);
      case PhysiqueGoal.classicPhysique:
        return ('Classic Physique', 'Symmetry, golden era proportions', Icons.accessibility_new);
      case PhysiqueGoal.bodybuilding:
        return ('Bodybuilding', 'Maximum muscle mass and density', Icons.fitness_center);
      case PhysiqueGoal.wellness:
        return ('Wellness', 'Lower body focus, glutes & legs', Icons.self_improvement);
      case PhysiqueGoal.generalFitness:
        return ('General Fitness', 'Health, longevity, feeling good', Icons.favorite);
      case PhysiqueGoal.strength:
        return ('Strength / Power', 'Focus on 1RM and power output', Icons.bolt);
      case PhysiqueGoal.fatLoss:
        return ('Fat Loss', 'Leaning out while maintaining muscle', Icons.local_fire_department);
      case PhysiqueGoal.muscleGain:
        return ('Hypertrophy', 'Overall muscle growth', Icons.add_circle_outline);
    }
  }

  Widget _buildFocusAreasStep() {
    final allMuscles = MuscleGroup.values;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus Areas',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Select muscle groups to prioritize',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allMuscles.map((muscle) {
              final isSelected = _focusAreas.contains(muscle);
              return FilterChip(
                label: Text(muscle.displayName),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _focusAreas.add(muscle);
                    } else {
                      _focusAreas.remove(muscle);
                    }
                  });
                },
                selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                checkmarkColor: AppTheme.primary,
                labelStyle: TextStyle(
                  color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 24),
          
          Text(
            'Add Custom Focus Area',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customFocusController,
                  decoration: const InputDecoration(
                    hintText: 'e.g., Upper chest, Long head tricep',
                    prefixIcon: Icon(Icons.add, color: AppTheme.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addCustomFocusArea,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
                child: const Icon(Icons.add),
              ),
            ],
          ),
          
          if (_customFocusAreas.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _customFocusAreas.map((area) {
                return Chip(
                  label: Text(area),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () {
                    setState(() => _customFocusAreas.remove(area));
                  },
                  backgroundColor: AppTheme.accent.withValues(alpha: 0.2),
                  labelStyle: const TextStyle(color: AppTheme.accent),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _addCustomFocusArea() {
    final text = _customFocusController.text.trim();
    if (text.isNotEmpty && !_customFocusAreas.contains(text)) {
      setState(() {
        _customFocusAreas.add(text);
        _customFocusController.clear();
      });
    }
  }

  Widget _buildHealthTrackingStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Health Tracking',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Track more than just workouts',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          
          _buildHealthToggle(
            icon: Icons.directions_run,
            title: 'Cardio Sessions',
            subtitle: 'Track running, cycling, HIIT',
            isEnabled: _trackCardio,
            onChanged: (value) => setState(() => _trackCardio = value),
          ),
          
          _buildHealthToggle(
            icon: Icons.bedtime,
            title: 'Sleep & Recovery',
            subtitle: 'Monitor sleep quality and HRV',
            isEnabled: _trackSleep,
            onChanged: (value) => setState(() => _trackSleep = value),
          ),
          
          _buildHealthToggle(
            icon: Icons.directions_walk,
            title: 'Daily Steps',
            subtitle: 'Track step count and activity',
            isEnabled: _trackSteps,
            onChanged: (value) => setState(() => _trackSteps = value),
          ),
          
          const SizedBox(height: 32),
          
          Text(
            'Connect Smartwatch',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Sync data from your wearable device',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: WatchBrand.values.map((watch) {
              final isSelected = _connectedWatch == watch;
              return GestureDetector(
                onTap: () => setState(() {
                  _connectedWatch = isSelected ? null : watch;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppTheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(watch.iconPath, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text(
                        watch.displayName,
                        style: TextStyle(
                          color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.check_circle, color: AppTheme.primary, size: 18),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          
          if (_connectedWatch != null) ...[
            const SizedBox(height: 16),
            GlassCard(
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'You\'ll be prompted to connect your ${_connectedWatch!.displayName} after setup.',
                      style: Theme.of(context).textTheme.bodySmall,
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

  Widget _buildHealthToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        isSelected: isEnabled,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isEnabled ? AppTheme.primary.withAlpha(51) : AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isEnabled ? AppTheme.primary : AppTheme.textMuted,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: isEnabled,
              onChanged: onChanged,
              activeColor: AppTheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    final isLastStep = _currentStep == _totalSteps - 1;
    
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _currentStep--),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: AppTheme.primary),
                ),
                child: const Text('Back'),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _handleNext,
              child: Text(isLastStep ? 'Get Started' : 'Continue'),
            ),
          ),
        ],
      ),
    );
  }

  void _handleNext() {
    if (_currentStep == 0) {
      if (_formKey.currentState?.validate() ?? false) {
        setState(() => _currentStep++);
      }
    } else if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _saveProfile();
    }
  }

  Future<void> _saveProfile() async {
    final userProvider = context.read<UserProvider>();
        await context.read<UserProvider>().saveUserProfile(
        name: _nameController.text.trim(),
        gender: _gender,
        height: double.parse(_heightController.text),
        weight: double.parse(_weightController.text),
        currentWeight: double.parse(_weightController.text),
        goalWeight: _goalWeightController.text.isNotEmpty 
            ? double.parse(_goalWeightController.text) 
            : null,
        weeklyWeightChangeRate: _weeklyWeightChangeRate, // NEW
        experienceLevel: _experienceLevel,
        trainingStyle: _trainingStyle,
        physiqueGoal: _physiqueGoal,
        focusAreas: _focusAreas,
        customFocusAreas: _customFocusAreas,
        trainingDaysPerWeek: _trainingDaysPerWeek,
        trackCardio: _trackCardio,
        trackSleep: _trackSleep,
        trackSteps: _trackSteps,
        connectedWatch: _connectedWatch,
      );
  }
}
