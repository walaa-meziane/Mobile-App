import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../../models/hydration_models.dart';

class HydrationProvider extends ChangeNotifier {
  HydrationSession? _currentSession;
  AnalysisResult? _lastResult;
  List<BodyHydrationRecord> _bodyHistory = [];
  List<SkinHydrationRecord> _skinHistory = [];
  List<FinalHydrationRecord> _finalHistory = [];
  bool _isLoading = false;
  String? _error;

  // Dashboard summary
  double _waterConsumedToday = 0;
  double _recommendedGoal = 2000;

  HydrationSession? get currentSession => _currentSession;
  AnalysisResult? get lastResult => _lastResult;
  List<BodyHydrationRecord> get bodyHistory => _bodyHistory;
  List<SkinHydrationRecord> get skinHistory => _skinHistory;
  List<FinalHydrationRecord> get finalHistory => _finalHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get waterConsumedToday => _waterConsumedToday;
  double get recommendedGoal => _recommendedGoal;
  double get progressPercent =>
      _recommendedGoal > 0 ? (_waterConsumedToday / _recommendedGoal).clamp(0, 1) : 0;

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ── DASHBOARD ───────────────────────────────────────────────────────────────

  Future<void> loadDashboard() async {
    try {
      final data = await ApiService.getBodyDashboard();
      final latest = data['latest_record'];
      if (latest != null) {
        final record = BodyHydrationRecord.fromJson(latest);
        _waterConsumedToday = record.waterConsumedToday;
        _recommendedGoal = record.recommendedWaterGoalMl;
      }
      notifyListeners();
    } catch (_) {}
  }

  // ── SESSION ─────────────────────────────────────────────────────────────────

  Future<bool> startSession(String activityLevel) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiService.startSession(activityLevel);
      await refreshCurrentSession();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> endSession() async {
    _isLoading = true;
    notifyListeners();
    try {
      await ApiService.endSession();
      _currentSession = null;
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentSession() async {
    try {
      final data = await ApiService.getCurrentSession();
      _currentSession = HydrationSession.fromJson(data);
      notifyListeners();
    } catch (_) {
      _currentSession = null;
    }
  }

  Future<bool> logWater(double amount) async {
    try {
      await ApiService.logWater(amount);
      _waterConsumedToday += amount;
      await refreshCurrentSession();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  // ── ANALYSIS ────────────────────────────────────────────────────────────────

  Future<AnalysisResult?> analyzeFinal({
    required String physicalActivity,
    required double waterConsumedToday,
    required String weather,
    required double electricalCapacitance,
    required double skinTemperature,
    required double skinConductance,
    required double ambientHumidity,
    required double ambientTemperature,
    required double timeOfDay,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await ApiService.analyzeFinal(
        physicalActivity: physicalActivity,
        waterConsumedToday: waterConsumedToday,
        weather: weather,
        electricalCapacitance: electricalCapacitance,
        skinTemperature: skinTemperature,
        skinConductance: skinConductance,
        ambientHumidity: ambientHumidity,
        ambientTemperature: ambientTemperature,
        timeOfDay: timeOfDay,
      );
      _lastResult = AnalysisResult.fromJson(data);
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

  // ── HISTORY ─────────────────────────────────────────────────────────────────

  Future<void> loadAllHistory() async {
    _isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getBodyHistory(),
        ApiService.getSkinHistory(),
        ApiService.getFinalHistory(),
      ]);
      _bodyHistory = results[0].map((e) => BodyHydrationRecord.fromJson(e)).toList();
      _skinHistory = results[1].map((e) => SkinHydrationRecord.fromJson(e)).toList();
      _finalHistory = results[2].map((e) => FinalHydrationRecord.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
