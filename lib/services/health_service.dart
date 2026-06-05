import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import '../models/health_data.dart';

/// Android Health Connect 연동 전담 서비스 (싱글톤)
class HealthService {
  static final HealthService _instance = HealthService._internal();
  factory HealthService() => _instance;
  HealthService._internal();

  final Health _health = Health();

  /// 읽어올 데이터 타입 목록 (CLAUDE.md 기준 — VO2MAX는 health 12.2.1에 미지원)
  /// health 패키지의 HealthDataType enum에 VO2MAX 상수가 없으므로 제외
  static const List<HealthDataType> _types = [
    HealthDataType.STEPS,
    HealthDataType.HEART_RATE,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.WORKOUT,
    HealthDataType.WEIGHT,
  ];

  /// Health Connect SDK 상태 확인
  /// - sdkAvailable: 정상 사용 가능 (Android 14+ 내장 포함)
  /// - sdkUnavailable: 미설치 (구형 Android, Play Store 설치 필요)
  /// - sdkNotSupported: 기기 미지원 (Android 8 미만)
  /// health 패키지의 getHealthConnectSdkStatus()는 null 반환 가능
  /// (iOS의 경우 null 반환) → null 시 sdkUnavailable 처리
  Future<HealthConnectSdkStatus> getHealthConnectStatus() async {
    return await _health.getHealthConnectSdkStatus() ??
        HealthConnectSdkStatus.sdkUnavailable;
  }

  /// 11개 타입에 대한 읽기 권한 한번에 요청
  Future<bool> requestPermissions() async {
    return await _health.requestAuthorization(_types);
  }

  /// 오늘 00:00 ~ 현재 시각 데이터 읽기
  /// Health Connect 오류 또는 권한 취소 시 빈 목록 반환
  Future<List<HealthRecord>> fetchTodayData() async {
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day); // 오늘 자정

      final points = await _health.getHealthDataFromTypes(
        startTime: midnight,
        endTime: now,
        types: _types,
      );

      // HealthDataPoint 리스트 → HealthRecord 리스트로 변환
      return points.map(_toHealthRecord).toList();
    } catch (e) {
      // Health Connect 크래시 또는 권한 취소 시 조용히 빈 목록 반환
      debugPrint('[HealthService] fetchTodayData 오류: $e');
      return [];
    }
  }

  /// HealthDataPoint → HealthRecord 변환
  /// NumericHealthValue 타입인 경우에만 numericValue 추출, 아니면 0.0
  HealthRecord _toHealthRecord(HealthDataPoint p) {
    final value = p.value is NumericHealthValue
        ? (p.value as NumericHealthValue).numericValue.toDouble()
        : 0.0;

    return HealthRecord(
      type: p.type,
      value: value,
      unit: p.unit.name, // HealthDataUnit enum → String 변환
      dateFrom: p.dateFrom,
      dateTo: p.dateTo,
      sourceApp: p.sourceId, // 출처 앱 패키지명 (Samsung Health, COROS 구분용)
    );
  }
}
