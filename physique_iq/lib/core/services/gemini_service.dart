import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/env.dart';
import '../models/models.dart';

/// Service to handle interactions with Google Gemini API
class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  GenerativeModel? _model;
  bool _initialized = false;

  void _init() {
    if (_initialized) return;
    
    if (Env.geminiApiKey == 'YOUR_API_KEY_HERE') {
      debugPrint('⚠️ Gemini API Key is missing in lib/core/config/env.dart');
      return;
    }
    
    try {
      _model = GenerativeModel(
        model: 'gemini-3-flash-preview',  
        apiKey: Env.geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7, // Creative but focused
          maxOutputTokens: 100, // Keep it short
        ),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Error initializing Gemini: $e');
    }
  }

  /// Generate a motivational insight based on raw metrics
  /// e.g., type="Volume Increase", data="10% on Chest"
  Future<String?> generateMotivationalInsight(String type, String data) async {
    _init();
    if (_model == null) return null;

    final prompt = '''
Act as an elite strength & conditioning coach. 
The user achieved this training milestone:
Insight Type: $type
Data: $data

Write a motivating, specific comment (max 50 words) to encourage them. 
Include the specific details from the data (exercise names, muscles, etc).
Use emojis. Focus on their progress and next steps.
''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      return response.text?.trim();
    } catch (e) {
      debugPrint('Gemini Insight Error: $e');
      // Rethrow to allow UI to handle error if needed, or just return null for insights (silent fail is ok for insights)
      return null; 
    }
  }

  /// Get a concise form tip or cue for a specific exercise
  Future<String?> getExerciseTip(String exerciseName, {PhysiqueGoal? goal}) async {
    _init();
    if (_model == null) throw Exception('API Key Invalid or Model Init Failed');

    String focus = "Perfect Form";
    if (goal != null) {
      if (goal == PhysiqueGoal.strength) {
        focus = "Explosive Power & Max Force";
      } else if (goal == PhysiqueGoal.muscleGain || goal == PhysiqueGoal.bodybuilding) {
         focus = "Time Under Tension & Muscle Squeeze";
      } else if (goal == PhysiqueGoal.fatLoss) {
         focus = "Metabolic Intensity & Constant Movement";
      }
    }

    final prompt = '''
Give me one single, powerful internal cue for performing "$exerciseName" for $focus. 
Max 10 words. No intro. Just the cue.
Example for Squat (Strength): "Drive up like a rocket."
''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      return response.text?.trim();
    } catch (e) {
      debugPrint('Gemini Tip Error: $e');
      throw Exception('Gemini Error: $e');
    }
  }
}
