import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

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
import '../../../core/models/models.dart';
import '../../../core/database/database_helper.dart';

// Weight Entry Model
class WeightEntry {
  final String id;
  final DateTime date;
  final double weight;
  final String? notes;

  WeightEntry({required this.id, required this.date, required this.weight, this.notes});

  Map<String, dynamic> toMap() => {'id': id, 'date': date.toIso8601String(), 'weight': weight, 'notes': notes};

  factory WeightEntry.fromMap(Map<String, dynamic> m) => WeightEntry(
    id: m['id'],
    date: DateTime.parse(m['date']),
    weight: m['weight'],
    notes: m['notes'],
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
