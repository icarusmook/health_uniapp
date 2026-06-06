import 'package:health/health.dart';

/// Health Connect에서 읽어온 건강 데이터 단일 레코드
class HealthRecord {
  final HealthDataType type;
  final double value;
  final String unit;
  final DateTime dateFrom;
  final DateTime dateTo;
  final String sourceApp; // Health Connect 출처 앱 패키지명

  /// WORKOUT 레코드 전용 — WorkoutHealthValue에서 직접 추출한 내장 칼로리 (kcal)
  /// 운동별 소모 칼로리의 1차 소스. 0이면 windowed ACTIVE_ENERGY_BURNED로 폴백.
  final double workoutCalories;

  /// WORKOUT 레코드 전용 — WorkoutHealthValue.totalDistance (미터 단위)
  /// 0이면 windowed DISTANCE_DELTA 합산으로 폴백.
  final double workoutDistanceM;

  const HealthRecord({
    required this.type,
    required this.value,
    required this.unit,
    required this.dateFrom,
    required this.dateTo,
    required this.sourceApp,
    this.workoutCalories = 0,
    this.workoutDistanceM = 0,
  });

  /// sourceApp 패키지명으로 기기 이름 판별
  /// Samsung Health 패키지: com.sec.android.app.shealth 또는 com.samsung.health
  String get deviceName {
    final src = sourceApp.toLowerCase();
    if (src.contains('samsung') || src.contains('shealth')) return 'Galaxy Watch';
    if (src.contains('coros')) return 'COROS';
    return sourceApp;
  }

  @override
  String toString() {
    final from =
        '${dateFrom.hour}:${dateFrom.minute.toString().padLeft(2, '0')}';
    final to = '${dateTo.hour}:${dateTo.minute.toString().padLeft(2, '0')}';
    return '[$deviceName] ${type.name}: $value $unit  $from~$to';
  }
}
