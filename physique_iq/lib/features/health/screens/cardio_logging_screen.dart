import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';
import '../providers/cardio_provider.dart';

class CardioLoggingScreen extends StatefulWidget {
  const CardioLoggingScreen({super.key});

  @override
  State<CardioLoggingScreen> createState() => _CardioLoggingScreenState();
}

class _CardioLoggingScreenState extends State<CardioLoggingScreen> {
  final _db = DatabaseHelper.instance;
  
  CardioType _selectedType = CardioType.running;
  int _durationMinutes = 30;
  double _distance = 5.0;
  int? _avgHeartRate;
  int? _calories;
  final _notesController = TextEditingController();
  
  bool _isSaving = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTypeSelector(),
                      const SizedBox(height: 24),
                      _buildDurationPicker(),
                      const SizedBox(height: 24),
                      _buildDistanceInput(),
                      const SizedBox(height: 24),
                      _buildOptionalFields(),
                      const SizedBox(height: 24),
                      _buildNotesInput(),
                    ],
                  ),
                ),
              ),
              _buildSaveButton(),
            ],
          ),
        ),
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
              'Log Cardio',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activity Type',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: CardioType.values.map((type) {
            final isSelected = _selectedType == type;
            return GestureDetector(
              onTap: () => setState(() => _selectedType = type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primary.withAlpha(51) : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(type.icon, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      type.displayName,
                      style: TextStyle(
                        color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDurationPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Duration',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: AppTheme.primary),
                    iconSize: 32,
                    onPressed: () {
                      if (_durationMinutes > 5) {
                        setState(() => _durationMinutes -= 5);
                      }
                    },
                  ),
                  const SizedBox(width: 24),
                  Text(
                    '$_durationMinutes',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    ' min',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: AppTheme.primary),
                    iconSize: 32,
                    onPressed: () {
                      setState(() => _durationMinutes += 5);
                    },
                  ),
                ],
              ),
              Slider(
                value: _durationMinutes.toDouble(),
                min: 5,
                max: 180,
                divisions: 35,
                activeColor: AppTheme.primary,
                inactiveColor: AppTheme.surfaceLight,
                onChanged: (value) {
                  setState(() => _durationMinutes = value.round());
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDistanceInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Distance (km)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: AppTheme.accent),
                iconSize: 32,
                onPressed: () {
                  if (_distance > 0.5) {
                    setState(() => _distance -= 0.5);
                  }
                },
              ),
              const SizedBox(width: 24),
              Text(
                _distance.toStringAsFixed(1),
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                ' km',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 24),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.accent),
                iconSize: 32,
                onPressed: () {
                  setState(() => _distance += 0.5);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOptionalFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Optional Details',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Icon(Icons.favorite, color: AppTheme.error),
                    const SizedBox(height: 8),
                    TextField(
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        hintText: '---',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                      onChanged: (value) {
                        _avgHeartRate = int.tryParse(value);
                      },
                    ),
                    Text(
                      'Avg HR',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Icon(Icons.local_fire_department, color: AppTheme.accent),
                    const SizedBox(height: 8),
                    TextField(
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        hintText: '---',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                      onChanged: (value) {
                        _calories = int.tryParse(value);
                      },
                    ),
                    Text(
                      'Calories',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotesInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notes',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'How did it feel? Any observations...',
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: Colors.white.withAlpha(25)),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveCardioSession,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.success,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Save Cardio Session'),
          ),
        ),
      ),
    );
  }

  Future<void> _saveCardioSession() async {
    setState(() => _isSaving = true);

    final session = CardioSession(
      id: const Uuid().v4(),
      date: DateTime.now(),
      type: _selectedType,
      duration: Duration(minutes: _durationMinutes),
      distanceKm: _distance,
      caloriesBurned: _calories,
      avgHeartRate: _avgHeartRate,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    // Save to database
    final db = await _db.database;
    await db.insert('cardio_sessions', session.toMap());

    setState(() => _isSaving = false);
    
    if (mounted) {
      // Add to provider for immediate UI update
      final cardioProvider = Provider.of<CardioProvider>(context, listen: false);
      await cardioProvider.addSession(session);
      
      Navigator.pop(context, session);
    }
  }
}
