import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../../models/hydration_models.dart';
import '../../models/user_model.dart';

class HydrationProvider extends ChangeNotifier {
  HydrationSession? _currentSession;
  AnalysisResult? _lastResult;
  List<BodyHydrationRecord> _bodyHistory = [];
  List<SkinHydrationRecord> _skinHistory = [];
  List<FinalHydrationRecord> _finalHistory = [];
  bool _isLoading = false;
  String? _error;
  double _recommendedGoal = 2000;

  HydrationProvider() {
    _loadPersistedGoal();
  }

  Future<void> _loadPersistedGoal() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble('recommended_goal');
    if (saved != null) {
      _recommendedGoal = saved;
      notifyListeners();
    }
  }

  Future<void> _savePersistedGoal(double goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('recommended_goal', goal);
  }

  HydrationSession? get currentSession => _currentSession;
  AnalysisResult? get lastResult => _lastResult;
  List<BodyHydrationRecord> get bodyHistory => _bodyHistory;
  List<SkinHydrationRecord> get skinHistory => _skinHistory;
  List<FinalHydrationRecord> get finalHistory => _finalHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get recommendedGoal => _recommendedGoal;

  double get waterConsumedToday =>
      _currentSession?.totalConsumedMl ?? 0.0;

  double get progressPercent =>
      _recommendedGoal > 0
          ? (waterConsumedToday / _recommendedGoal).clamp(0.0, 1.0)
          : 0.0;

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ✅ تصفير كل البيانات عند logout
  void clearAll() {
    _currentSession = null;
    _lastResult = null;
    _bodyHistory = [];
    _skinHistory = [];
    _finalHistory = [];
    _recommendedGoal = 2000;
    _error = null;
    notifyListeners();
  }

  // ── SESSION ───────────────────────────────────────────────────────────────

  Future<bool> startSession({
    required String activityLevel,
    double? ambientTemperature,
    double? ambientHumidity,
    double pendingWaterMl = 0,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiService.startSession(
        activityLevel: activityLevel,
        ambientTemperature: ambientTemperature,
        ambientHumidity: ambientHumidity,
      );
      await refreshCurrentSession();

      if (pendingWaterMl > 0) {
        await ApiService.logWater(pendingWaterMl);
        await refreshCurrentSession();
      }

      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> endSession() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiService.endSession();
      _currentSession = null;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentSession() async {
    try {
      final data = await ApiService.getCurrentSession();
      if (data['active_session'] == null) {
        _currentSession = null;
      } else {
        _currentSession =
            HydrationSession.fromJson(data['active_session']);
      }
      notifyListeners();
    } catch (_) {
      _currentSession = null;
      notifyListeners();
    }
  }

  Future<bool> logWater(double amount) async {
    try {
      await ApiService.logWater(amount);
      await refreshCurrentSession();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }
  Future<bool> undoWater({int? logId}) async {
    try {
      await ApiService.undoWater(logId: logId);
      await refreshCurrentSession();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  // ── DASHBOARD ─────────────────────────────────────────────────────────────

  Future<void> loadDashboard({UserProfile? profile}) async {
    try {
      await refreshCurrentSession();

      final data = await ApiService.getBodyDashboard();
      final latest = data['latest_record'];
      if (latest != null) {
        final record = BodyHydrationRecord.fromJson(latest);
        _recommendedGoal = record.recommendedWaterGoalMl;
        _savePersistedGoal(_recommendedGoal);
      }

      await _loadLastResult();

      notifyListeners();
    } catch (_) {}
  }

  Future<void> _loadLastResult() async {
    try {
      final history = await ApiService.getFinalHistory();
      if (history.isNotEmpty) {
        final latest = history.first;
        _lastResult = AnalysisResult(
          bodyStatus:        latest['body_record']?['predicted_hydration_level'] ?? '',
          bodyPercentage:    (latest['body_record']?['hydration_percentage'] as num?)?.toDouble() ?? 0.0,
          bodyConfidence:    0.0,
          skinStatus:        latest['skin_record']?['predicted_hydration_level'] ?? '',
          skinPercentage:    (latest['skin_record']?['hydration_percentage'] as num?)?.toDouble() ?? 0.0,
          skinConfidence:    0.0,
          finalStatus:       latest['final_status'] ?? '',
          finalPercentage:   (latest['final_percentage'] as num?)?.toDouble() ?? 0.0,
          advice:            latest['advice'] ?? '',
          vibrate:           false,
          remainingWaterMl:  0.0,
          recommendedGoalMl: 0.0,
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  // ── ANALYSIS ──────────────────────────────────────────────────────────────

  Future<AnalysisResult?> analyzeFinal({
    required double electricalCapacitance,
    required double skinTemperature,
    required double skinConductance,
    required double ambientHumidity,
    required double ambientTemperature,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await ApiService.analyzeFinal(
        electricalCapacitance: electricalCapacitance,
        skinTemperature: skinTemperature,
        skinConductance: skinConductance,
        ambientHumidity: ambientHumidity,
        ambientTemperature: ambientTemperature,
      );
      _lastResult = AnalysisResult.fromJson(data);

      if (_lastResult!.recommendedGoalMl > 0) {
        _recommendedGoal = _lastResult!.recommendedGoalMl;
        _savePersistedGoal(_recommendedGoal);
      }

      notifyListeners();
      return _lastResult;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── HISTORY ───────────────────────────────────────────────────────────────

  Future<void> loadAllHistory() async {
    _isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getBodyHistory(),
        ApiService.getSkinHistory(),
        ApiService.getFinalHistory(),
      ]);
      _bodyHistory =
          results[0].map((e) => BodyHydrationRecord.fromJson(e)).toList();
      _skinHistory =
          results[1].map((e) => SkinHydrationRecord.fromJson(e)).toList();
      _finalHistory =
          results[2].map((e) => FinalHydrationRecord.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}