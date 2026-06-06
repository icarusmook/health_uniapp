import 'package:health/health.dart';

/// Health Connect에서 읽어온 건강 데이터 단일 레코드
class HealthRecord {
  final HealthDataType type;
  final double value;
  final String unit;
  final DateTime dateFrom;
  final DateTime dateTo;
  final String sourceApp; // Health Connect 출처 앱 패키지명

  const HealthRecord({
    required this.type,
    required this.value,
    required this.unit,
    required this.dateFrom,
    required this.dateTo,
    required this.sourceApp,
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
