import 'package:flutter/material.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/models/models.dart';

class CardioProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<CardioSession> _sessions = [];
  bool _isLoading = false;

  List<CardioSession> get sessions => _sessions;
  bool get isLoading => _isLoading;

  CardioProvider() {
    loadSessions();
  }

  Future<void> loadSessions() async {
    _isLoading = true;
    notifyListeners();

    _sessions = await _db.getCardioSessions();
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addSession(CardioSession session) async {
    _sessions.insert(0, session);
    notifyListeners();
  }

  Future<void> deleteSession(String id) async {
    await _db.deleteCardioSession(id);
    _sessions.removeWhere((s) => s.id == id);
    notifyListeners();
  }
}
