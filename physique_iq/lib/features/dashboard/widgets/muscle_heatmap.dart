import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../core/models/models.dart';

/// Progressive Overload Score (POS) Algorithm:
/// - Compares current week's volume (weight × reps) to last week
/// - 100% = maintaining same volume (baseline)
/// - >100% = achieving progressive overload (gaining)
/// - <100% = volume decreased (declining)
/// 
/// Color coding:
/// - Green (≥105%): Progressing - you're overloading!
/// - Blue (95-105%): Steady - maintaining gains
/// - Red (<95%): Declining - volume dropped

class MuscleHeatmap extends StatelessWidget {
  final Map<MuscleGroup, double> progressScores; // Percentage scores (0-150+)
  final Map<MuscleGroup, ProgressionType> progressionData;

  const MuscleHeatmap({
    super.key,
    required this.progressScores,
    required this.progressionData,
  });


  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Header with View stats button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Muscle heatmap',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextButton(
                onPressed: () {
                  // TODO: Navigate to detailed stats
                },
                child: const Text(
                  'View stats',
                  style: TextStyle(color: AppTheme.error),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Front and Back body views
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildBodySection(context, progressionData, progressScores, isFront: true),
                const SizedBox(width: 40),
                _buildBodySection(context, progressionData, progressScores, isFront: false),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildLegend(context),
          const SizedBox(height: 16),
          _buildMuscleList(context, progressScores, progressionData),
        ],
      ),
    );
  }

  Widget _buildBodySection(
    BuildContext context,
    Map<MuscleGroup, ProgressionType> progressions,
    Map<MuscleGroup, double> scores,
    {required bool isFront}
  ) {
    return SizedBox(
      width: 140,
      height: 320,
      child: CustomPaint(
        painter: _BodyPainter(
          progressionData: progressions,
          progressScores: scores,
          isFront: isFront,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildLegend(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(context, 'Steady', AppTheme.muscleLow), // Blue
        _buildLegendItem(context, 'Progress', AppTheme.muscleMedium), // Green
        _buildLegendItem(context, 'Decline', AppTheme.muscleMax), // Red
      ],
    );
  }

  Widget _buildLegendItem(BuildContext context, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleList(BuildContext context, Map<MuscleGroup, double> scores, Map<MuscleGroup, ProgressionType> progressions) {
    // Filter to only muscles with scores and sort by score descending
    final sortedMuscles = scores.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Show top 6 active muscles with percentage
    return Column(
      children: sortedMuscles.take(6).map((entry) {
        final score = entry.value;
        final progression = progressions[entry.key] ?? ProgressionType.none;
        final color = _getColorForProgression(progression);
        
        // Format percentage with indicator arrow
        String percentText;
        if (score >= 105) {
          percentText = '${score.toInt()}% ↑';
        } else if (score >= 95) {
          percentText = '${score.toInt()}% →';
        } else if (score > 0) {
          percentText = '${score.toInt()}% ↓';
        } else {
          percentText = 'New';
        }
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.key.displayName,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text(
                percentText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  static Color _getColorForProgression(ProgressionType type) {
    switch (type) {
      case ProgressionType.none:
        return AppTheme.muscleNone;
      case ProgressionType.steady:
        return AppTheme.muscleLow; // Blue
      case ProgressionType.improving:
        return AppTheme.muscleMedium; // Green
      case ProgressionType.declining:
        return AppTheme.muscleMax; // Red
    }
  }
}

class _BodyPainter extends CustomPainter {
  final Map<MuscleGroup, ProgressionType> progressionData;
  final Map<MuscleGroup, double> progressScores;
  final bool isFront;

  _BodyPainter({
    required this.progressionData,
    required this.progressScores,
    required this.isFront,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Scale drawing to fit 140x320 canvas
    // Reference drawing is approx 200x400
    final scale = size.width / 200;
    canvas.scale(scale);
    
    final centerX = 100.0; // 200 / 2

    // Draw Silhouette / Base Body (Light Grey)
    _drawBodyOutline(canvas, centerX);

    if (isFront) {
      _paintFrontMuscles(canvas, centerX);
    } else {
      _paintBackMuscles(canvas, centerX);
    }
  }

  void _drawBodyOutline(Canvas canvas, double cx) {
    final paint = Paint()
      ..color = AppTheme.surfaceLight.withOpacity(0.5)
      ..style = PaintingStyle.fill;
      
    // Head
    canvas.drawOval(Rect.fromCenter(center: Offset(cx, 30), width: 36, height: 44), paint);
    // Neck
    canvas.drawRect(Rect.fromLTWH(cx - 10, 50, 20, 15), paint);
    // Torso Base
    // Limbs Base (simplified skeleton if needed, but muscles cover most)
  }

  void _paintFrontMuscles(Canvas canvas, double cx) {
    // Traps (Front visibility)
    _drawPath(canvas, _buildTrapsPath(cx), MuscleGroup.back); // Usually associated with back but visible

    // Delts (Shoulders)
    _drawPath(canvas, _buildDeltPath(cx, true), MuscleGroup.frontDelts); // Left
    _drawPath(canvas, _buildDeltPath(cx, false), MuscleGroup.frontDelts); // Right
    
    // Chest (Pecs)
    _drawPath(canvas, _buildPecPath(cx, true), MuscleGroup.chest);
    _drawPath(canvas, _buildPecPath(cx, false), MuscleGroup.chest);
    
    // Lats (Wings visible from front)
    _drawPath(canvas, _buildLatFrontPath(cx, true), MuscleGroup.lats);
    _drawPath(canvas, _buildLatFrontPath(cx, false), MuscleGroup.lats);

    // Biceps
    _drawPath(canvas, _buildBicepPath(cx, true), MuscleGroup.biceps);
    _drawPath(canvas, _buildBicepPath(cx, false), MuscleGroup.biceps);

    // Forearms
    _drawPath(canvas, _buildForearmPath(cx, true), MuscleGroup.forearms);
    _drawPath(canvas, _buildForearmPath(cx, false), MuscleGroup.forearms);

    // Abs (6-pack grid)
    _drawAbs(canvas, cx);
    
    // Obliques (Sides)
    _drawPath(canvas, _buildObliquePath(cx, true), MuscleGroup.abs); // Grouped with abs usually
    _drawPath(canvas, _buildObliquePath(cx, false), MuscleGroup.abs);

    // Quads
    _drawPath(canvas, _buildQuadPath(cx, true), MuscleGroup.quads);
    _drawPath(canvas, _buildQuadPath(cx, false), MuscleGroup.quads);
    
    // Calves (Front Tibialis/Inner)
    _drawPath(canvas, _buildCalfFrontPath(cx, true), MuscleGroup.calves);
    _drawPath(canvas, _buildCalfFrontPath(cx, false), MuscleGroup.calves);
  }

  void _paintBackMuscles(Canvas canvas, double cx) {
    // Traps (Upper/Mid)
    _drawPath(canvas, _buildTrapsBackPath(cx), MuscleGroup.back);

    // Rear Delts
    _drawPath(canvas, _buildDeltBackPath(cx, true), MuscleGroup.rearDelts);
    _drawPath(canvas, _buildDeltBackPath(cx, false), MuscleGroup.rearDelts);

    // Lats (Main Back)
    _drawPath(canvas, _buildLatBackPath(cx, true), MuscleGroup.lats);
    _drawPath(canvas, _buildLatBackPath(cx, false), MuscleGroup.lats);
    
    // Lower Back (Erectors)
    _drawPath(canvas, _buildLowerBackPath(cx), MuscleGroup.back);

    // Triceps
    _drawPath(canvas, _buildTricepPath(cx, true), MuscleGroup.triceps);
    _drawPath(canvas, _buildTricepPath(cx, false), MuscleGroup.triceps);

    // Glutes
    _drawPath(canvas, _buildGlutePath(cx, true), MuscleGroup.glutes);
    _drawPath(canvas, _buildGlutePath(cx, false), MuscleGroup.glutes);

    // Hamstrings
    _drawPath(canvas, _buildHamstringPath(cx, true), MuscleGroup.hamstrings);
    _drawPath(canvas, _buildHamstringPath(cx, false), MuscleGroup.hamstrings);

    // Calves (Back)
    _drawPath(canvas, _buildCalfBackPath(cx, true), MuscleGroup.calves);
    _drawPath(canvas, _buildCalfBackPath(cx, false), MuscleGroup.calves);
  }

  void _drawPath(Canvas canvas, Path path, MuscleGroup muscle) {
    final type = progressionData[muscle] ?? ProgressionType.none;
    final color = MuscleHeatmap._getColorForProgression(type);
    
    canvas.drawPath(path, Paint()..color = color ..style = PaintingStyle.fill);
    // Draw simple white outline for definition
    canvas.drawPath(path, Paint()..color = Colors.white.withOpacity(0.2) ..style = PaintingStyle.stroke ..strokeWidth = 1);
  }
  
  void _drawAbs(Canvas canvas, double cx) {
    if ((progressionData[MuscleGroup.abs] ?? ProgressionType.none) == ProgressionType.none) {
      // Draw placeholders if inactive
    }
    // 6 segments
    for (int i = 0; i < 3; i++) {
       double y = 110.0 + (i * 14);
       // Left
       _drawPath(canvas, _buildAbRect(cx - 16, y, 14, 12), MuscleGroup.abs);
       // Right
       _drawPath(canvas, _buildAbRect(cx + 2, y, 14, 12), MuscleGroup.abs);
    }
  }

  Path _buildAbRect(double x, double y, double w, double h) {
    return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(2)));
  }

  // --- Path Builders (Approximate Anatomical Shapes) ---

  Path _buildPecPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
      path.moveTo(cx - 2, 70);
      path.lineTo(cx - 35, 65); // Shoulder point
      path.quadraticBezierTo(cx - 40, 90, cx - 35, 95); // Armpit
      path.lineTo(cx - 5, 95); // Sternum bottom
      path.lineTo(cx - 2, 70); // Sternum top
    } else {
      path.moveTo(cx + 2, 70);
      path.lineTo(cx + 35, 65);
      path.quadraticBezierTo(cx + 40, 90, cx + 35, 95);
      path.lineTo(cx + 5, 95);
      path.lineTo(cx + 2, 70);
    }
    return path;
  }
  
  Path _buildDeltPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
       path.moveTo(cx - 36, 64);
       path.quadraticBezierTo(cx - 55, 65, cx - 50, 85); // Outer curve
       path.lineTo(cx - 38, 75); // Inner curve
    } else {
       path.moveTo(cx + 36, 64);
       path.quadraticBezierTo(cx + 55, 65, cx + 50, 85);
       path.lineTo(cx + 38, 75);
    }
    return path;
  }

  Path _buildTrapsPath(double cx) {
    final path = Path();
    path.moveTo(cx - 15, 50);
    path.lineTo(cx - 30, 60);
    path.lineTo(cx + 30, 60);
    path.lineTo(cx + 15, 50);
    path.close();
    return path;
  }
  
  Path _buildLatFrontPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
      path.moveTo(cx - 35, 98); // Under armpit
      path.lineTo(cx - 40, 130);
      path.lineTo(cx - 25, 140); 
      path.lineTo(cx - 25, 100);
    } else {
      path.moveTo(cx + 35, 98);
      path.lineTo(cx + 40, 130);
      path.lineTo(cx + 25, 140);
      path.lineTo(cx + 25, 100);
    }
    return path;
  }
  
  Path _buildObliquePath(double cx, bool isLeft) {
     final path = Path();
     if (isLeft) {
       path.moveTo(cx - 25, 100);
       path.lineTo(cx - 25, 140); // Hip
       path.lineTo(cx - 15, 150); // Pelvis
       path.lineTo(cx - 15, 110);
     } else {
       path.moveTo(cx + 25, 100);
       path.lineTo(cx + 25, 140);
       path.lineTo(cx + 15, 150);
       path.lineTo(cx + 15, 110);
     }
     return path;
  }

  Path _buildBicepPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
       path.addOval(Rect.fromLTWH(cx - 52, 85, 14, 25));
    } else {
       path.addOval(Rect.fromLTWH(cx + 38, 85, 14, 25));
    }
    return path;
  }
  
  Path _buildForearmPath(double cx, bool isLeft) {
    final path = Path();
    // Simplified forearm
    if (isLeft) {
      path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 54, 112, 12, 40), Radius.circular(4)));
    } else {
      path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 42, 112, 12, 40), Radius.circular(4)));
    }
    return path;
  }
  
  Path _buildQuadPath(double cx, bool isLeft) {
    // Teardrop shape for quad
    final path = Path();
    if (isLeft) {
      path.moveTo(cx - 15, 155); // Top inner
      path.lineTo(cx - 35, 155); // Top outer
      path.quadraticBezierTo(cx - 38, 200, cx - 30, 220); // Outer curve to knee
      path.lineTo(cx - 15, 220); // Knee inner
      path.quadraticBezierTo(cx - 10, 190, cx - 15, 155); // Inner curve
    } else {
      path.moveTo(cx + 15, 155);
      path.lineTo(cx + 35, 155);
      path.quadraticBezierTo(cx + 38, 200, cx + 30, 220);
      path.lineTo(cx + 15, 220);
      path.quadraticBezierTo(cx + 10, 190, cx + 15, 155);
    }
    return path;
  }
  
  Path _buildCalfFrontPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
      path.moveTo(cx - 30, 230);
      path.lineTo(cx - 20, 230);
      path.lineTo(cx - 18, 280);
      path.lineTo(cx - 25, 280);
      path.close();
    } else {
      path.moveTo(cx + 30, 230);
      path.lineTo(cx + 20, 230);
      path.lineTo(cx + 18, 280);
      path.lineTo(cx + 25, 280);
      path.close();
    }
    return path;
  }
  
  // -- BACK PATHS --
  
  Path _buildTrapsBackPath(double cx) {
     final path = Path();
     path.moveTo(cx, 50); // Neck base
     path.lineTo(cx - 30, 60);
     path.lineTo(cx, 110); // Mid back point
     path.lineTo(cx + 30, 60);
     path.close();
     return path;
  }
  
  Path _buildDeltBackPath(double cx, bool isLeft) {
     return _buildDeltPath(cx, isLeft); // Similar shape from back
  }
  
  Path _buildLatBackPath(double cx, bool isLeft) {
    final path = Path();
    if (isLeft) {
      path.moveTo(cx, 110);
      path.lineTo(cx - 25, 90); // Under Trap
      path.lineTo(cx - 40, 100); // Armpit
      path.lineTo(cx - 30, 140); // Hip
      path.lineTo(cx, 140); // Spine
    } else {
      path.moveTo(cx, 110);
      path.lineTo(cx + 25, 90);
      path.lineTo(cx + 40, 100);
      path.lineTo(cx + 30, 140);
      path.lineTo(cx, 140);
    }
    return path;
  }
  
  Path _buildLowerBackPath(double cx) {
    // Christmas tree / Erectors
    final path = Path();
    path.moveTo(cx, 140);
    path.lineTo(cx - 15, 155);
    path.lineTo(cx + 15, 155);
    path.close();
    return path;
  }
  
  Path _buildTricepPath(double cx, bool isLeft) {
    // Back of arm
     final path = Path();
    if (isLeft) {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 52, 85, 14, 25), Radius.circular(4)));
    } else {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 38, 85, 14, 25), Radius.circular(4)));
    }
    return path;
  }
  
  Path _buildGlutePath(double cx, bool isLeft) {
     final path = Path();
     if (isLeft) {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 35, 155, 33, 25), Radius.circular(8)));
     } else {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 2, 155, 33, 25), Radius.circular(8)));
     }
     return path;
  }
  
  Path _buildHamstringPath(double cx, bool isLeft) {
     final path = Path();
     if (isLeft) {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 32, 185, 28, 40), Radius.circular(6)));
     } else {
       path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 4, 185, 28, 40), Radius.circular(6)));
     }
     return path;
  }
  
  Path _buildCalfBackPath(double cx, bool isLeft) {
    final path = Path();
    // Diamond shape
    if (isLeft) {
      path.moveTo(cx - 32, 230);
      path.quadraticBezierTo(cx - 35, 245, cx - 30, 260);
      path.lineTo(cx - 18, 230);
      path.close();
    } else {
      path.moveTo(cx + 32, 230);
      path.quadraticBezierTo(cx + 35, 245, cx + 30, 260);
      path.lineTo(cx + 18, 230);
      path.close();
    }
    return path;
  }


  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
