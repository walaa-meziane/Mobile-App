// ── WATER LOG ─────────────────────────────────────────────────────────────────

class WaterLog {
  final int id;
  final double amount;
  final DateTime time;

  const WaterLog({required this.id, required this.amount, required this.time});

  factory WaterLog.fromJson(Map<String, dynamic> j) => WaterLog(
        id: j['id'],
        amount: (j['amount'] as num).toDouble(),
        time: DateTime.parse(j['time']),
      );
}

// ── HYDRATION SESSION ─────────────────────────────────────────────────────────

class HydrationSession {
  final int id;
  final String activityLevel;
  final String weather;           // ← جديد
  final double? ambientTemperature; // ← جديد
  final double? ambientHumidity;    // ← جديد
  final double totalConsumedMl;   // ← جديد (من total_consumed_ml)
  final DateTime startTime;
  final DateTime? endTime;
  final double? totalConsumed;
  final bool isActive;
  final List<WaterLog> logs;

  const HydrationSession({
    required this.id,
    required this.activityLevel,
    required this.weather,
    this.ambientTemperature,
    this.ambientHumidity,
    required this.totalConsumedMl,
    required this.startTime,
    this.endTime,
    this.totalConsumed,
    required this.isActive,
    required this.logs,
  });

  factory HydrationSession.fromJson(Map<String, dynamic> j) => HydrationSession(
        id: j['id'],
        activityLevel: j['activity_level'] ?? 'Moderate',
        weather: j['weather'] ?? 'Normal',
        ambientTemperature: (j['ambient_temperature'] as num?)?.toDouble(),
        ambientHumidity: (j['ambient_humidity'] as num?)?.toDouble(),
        totalConsumedMl: (j['total_consumed_ml'] as num?)?.toDouble() ?? 0.0,
        startTime: DateTime.parse(j['start_time']),
        endTime: j['end_time'] != null ? DateTime.parse(j['end_time']) : null,
        totalConsumed: (j['total_consumed'] as num?)?.toDouble(),
        isActive: j['is_active'] ?? true,
        logs: (j['logs'] as List<dynamic>? ?? [])
            .map((e) => WaterLog.fromJson(e))
            .toList(),
      );

  // مجموع الماء من الـ logs
  double get waterConsumedMl =>
      logs.fold(0.0, (sum, log) => sum + log.amount);
}

// ── BODY HYDRATION RECORD ─────────────────────────────────────────────────────

class BodyHydrationRecord {
  final int id;
  final String physicalActivity;
  final double waterConsumedToday;
  final String weather;
  final double recommendedWaterGoalMl;
  final double remainingWaterMl;
  final String predictedHydrationLevel;
  final double hydrationPercentage; // ← جديد
  final DateTime createdAt;

  const BodyHydrationRecord({
    required this.id,
    required this.physicalActivity,
    required this.waterConsumedToday,
    required this.weather,
    required this.recommendedWaterGoalMl,
    required this.remainingWaterMl,
    required this.predictedHydrationLevel,
    required this.hydrationPercentage,
    required this.createdAt,
  });

  factory BodyHydrationRecord.fromJson(Map<String, dynamic> j) =>
      BodyHydrationRecord(
        id: j['id'],
        physicalActivity: j['physical_activity'] ?? '',
        waterConsumedToday: (j['water_consumed_today'] as num).toDouble(),
        weather: j['weather'] ?? 'Normal',
        recommendedWaterGoalMl:
            (j['recommended_water_goal_ml'] as num).toDouble(),
        remainingWaterMl: (j['remaining_water_ml'] as num).toDouble(),
        predictedHydrationLevel: j['predicted_hydration_level'] ?? '',
        hydrationPercentage:
            (j['hydration_percentage'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.parse(j['created_at']),
      );
}

// ── SKIN HYDRATION RECORD ─────────────────────────────────────────────────────

class SkinHydrationRecord {
  final int id;
  final double? electricalCapacitance;
  final double? skinTemperature;
  final double? skinConductance;
  final double? ambientHumidity;
  final double? ambientTemperature;
  final double? timeOfDay;
  final String predictedHydrationLevel;
  final double hydrationPercentage; // ← جديد
  final DateTime createdAt;

  const SkinHydrationRecord({
    required this.id,
    this.electricalCapacitance,
    this.skinTemperature,
    this.skinConductance,
    this.ambientHumidity,
    this.ambientTemperature,
    this.timeOfDay,
    required this.predictedHydrationLevel,
    required this.hydrationPercentage,
    required this.createdAt,
  });

  factory SkinHydrationRecord.fromJson(Map<String, dynamic> j) =>
      SkinHydrationRecord(
        id: j['id'],
        electricalCapacitance:
            (j['electrical_capacitance'] as num?)?.toDouble(),
        skinTemperature: (j['skin_temperature'] as num?)?.toDouble(),
        skinConductance: (j['skin_conductance'] as num?)?.toDouble(),
        ambientHumidity: (j['ambient_humidity'] as num?)?.toDouble(),
        ambientTemperature: (j['ambient_temperature'] as num?)?.toDouble(),
        timeOfDay: (j['time_of_day'] as num?)?.toDouble(),
        predictedHydrationLevel: j['predicted_hydration_level'] ?? '',
        hydrationPercentage:
            (j['hydration_percentage'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.parse(j['created_at']),
      );
}

// ── FINAL HYDRATION RECORD ────────────────────────────────────────────────────

class FinalHydrationRecord {
  final int id;
  final BodyHydrationRecord? bodyRecord;
  final SkinHydrationRecord? skinRecord;
  final String finalStatus;
  final double finalPercentage; // ← جديد
  final String advice;
  final DateTime createdAt;

  const FinalHydrationRecord({
    required this.id,
    this.bodyRecord,
    this.skinRecord,
    required this.finalStatus,
    required this.finalPercentage,
    required this.advice,
    required this.createdAt,
  });

  factory FinalHydrationRecord.fromJson(Map<String, dynamic> j) =>
      FinalHydrationRecord(
        id: j['id'],
        bodyRecord: j['body_record'] != null
            ? BodyHydrationRecord.fromJson(j['body_record'])
            : null,
        skinRecord: j['skin_record'] != null
            ? SkinHydrationRecord.fromJson(j['skin_record'])
            : null,
        finalStatus: j['final_status'] ?? '',
        finalPercentage:
            (j['final_percentage'] as num?)?.toDouble() ?? 0.0,
        advice: j['advice'] ?? '',
        createdAt: DateTime.parse(j['created_at']),
      );
}

// ── ANALYSIS RESULT ───────────────────────────────────────────────────────────

class AnalysisResult {
  final String bodyStatus;
  final double bodyPercentage;   // ← Water-based %
  final double bodyConfidence;   // ← AI confidence
  final String skinStatus;
  final double skinPercentage;   // ← AI Probability %
  final double skinConfidence;
  final String finalStatus;
  final double finalPercentage;  // ← متوسط Body + Skin
  final String advice;
  final bool vibrate;
  final double remainingWaterMl;
  final double recommendedGoalMl;

  const AnalysisResult({
    required this.bodyStatus,
    required this.bodyPercentage,
    required this.bodyConfidence,
    required this.skinStatus,
    required this.skinPercentage,
    required this.skinConfidence,
    required this.finalStatus,
    required this.finalPercentage,
    required this.advice,
    required this.vibrate,
    required this.remainingWaterMl,
    required this.recommendedGoalMl,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
        bodyStatus: j['body_status'] ?? '',
        bodyPercentage: (j['body_percentage'] as num?)?.toDouble() ?? 0.0,
        bodyConfidence: (j['body_confidence'] as num?)?.toDouble() ?? 0.0,
        skinStatus: j['skin_status'] ?? '',
        skinPercentage: (j['skin_percentage'] as num?)?.toDouble() ?? 0.0,
        skinConfidence: (j['skin_confidence'] as num?)?.toDouble() ?? 0.0,
        finalStatus: j['final_status'] ?? '',
        finalPercentage: (j['final_percentage'] as num?)?.toDouble() ?? 0.0,
        advice: j['advice'] ?? '',
        vibrate: j['vibration'] ?? false,
        remainingWaterMl:
            (j['remaining_water_ml'] as num?)?.toDouble() ?? 0.0,
        recommendedGoalMl:
            (j['recommended_water_goal_ml'] as num?)?.toDouble() ?? 0.0,
      );
}