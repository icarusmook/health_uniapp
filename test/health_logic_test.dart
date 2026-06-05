import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_uniapp/models/aggregated_data.dart';
import 'package:health_uniapp/models/health_data.dart';
import 'package:health_uniapp/services/health_service.dart';

void main() {
  group('getTimePeriod', () {
    test('0시 → 심야', () => expect(getTimePeriod(0), '심야'));
    test('4시 → 심야', () => expect(getTimePeriod(4), '심야'));
    test('5시 → 새벽', () => expect(getTimePeriod(5), '새벽'));
    test('9시 → 아침', () => expect(getTimePeriod(9), '아침'));
    test('10시 → 오전', () => expect(getTimePeriod(10), '오전'));
    test('11시 → 점심', () => expect(getTimePeriod(11), '점심'));
    test('12시 → 점심', () => expect(getTimePeriod(12), '점심'));
    test('18시 → 저녁', () => expect(getTimePeriod(18), '저녁'));
    test('23시 → 밤', () => expect(getTimePeriod(23), '밤'));
  });

  group('getExerciseName', () {
    test('56 → 러닝', () => expect(getExerciseName(56), '러닝'));
    test('79 → 산책', () => expect(getExerciseName(79), '산책'));
    test('999(미정의) → 운동', () => expect(getExerciseName(999), '운동'));
  });

  group('buildExerciseName', () {
    test('18시30분 + 56 → 저녁 러닝', () {
      final dt = DateTime(2026, 6, 6, 18, 30);
      expect(buildExerciseName(dt, 56), '저녁 러닝');
    });
    test('12시10분 + 79 → 점심 산책', () {
      final dt = DateTime(2026, 6, 6, 12, 10);
      expect(buildExerciseName(dt, 79), '점심 산책');
    });
  });

  group('WorkoutSession.paceString', () {
    test('5km 30분 → 6\'00"', () {
      final s = WorkoutSession(
        exerciseType: 56,
        startTime: DateTime(2026, 6, 6, 18, 0),
        endTime: DateTime(2026, 6, 6, 18, 30),
        distanceKm: 5.0,
        calories: 300,
        avgHeartRate: 150,
        deviceName: 'COROS',
      );
      expect(s.paceString, "6'00\"");
    });
    test('거리 0 → —', () {
      final s = WorkoutSession(
        exerciseType: 79,
        startTime: DateTime(2026, 6, 6, 12, 0),
        endTime: DateTime(2026, 6, 6, 12, 18),
        distanceKm: 0,
        calories: 80,
        avgHeartRate: 90,
        deviceName: 'Galaxy Watch',
      );
      expect(s.paceString, '—');
    });
  });

  group('deduplicateByPriority', () {
    final svc = HealthService();

    HealthRecord makeRecord(HealthDataType type, String source, int fromH, int toH, double val) {
      final date = DateTime(2026, 6, 6);
      return HealthRecord(
        type: type,
        value: val,
        unit: 'count',
        dateFrom: date.add(Duration(hours: fromH)),
        dateTo: date.add(Duration(hours: toH)),
        sourceApp: source,
      );
    }

    test('Galaxy와 COROS 겹치는 구간 → Galaxy 유지, COROS 제거', () {
      final galaxy = makeRecord(HealthDataType.HEART_RATE, 'com.samsung.shealth', 10, 12, 72.0);
      final coros  = makeRecord(HealthDataType.HEART_RATE, 'com.coros.app',       11, 13, 80.0);
      final result = svc.deduplicateByPriority([galaxy, coros]);
      expect(result.length, 1);
      expect(result.first.deviceName, 'Galaxy Watch');
    });

    test('시간대가 겹치지 않으면 둘 다 유지', () {
      final galaxy = makeRecord(HealthDataType.HEART_RATE, 'com.samsung.shealth', 8,  10, 72.0);
      final coros  = makeRecord(HealthDataType.HEART_RATE, 'com.coros.app',       14, 16, 80.0);
      final result = svc.deduplicateByPriority([galaxy, coros]);
      expect(result.length, 2);
    });

    test('WORKOUT 타입은 중복 제거 없이 둘 다 유지', () {
      final gWorkout = makeRecord(HealthDataType.WORKOUT, 'com.samsung.shealth', 12, 13, 79.0);
      final cWorkout = makeRecord(HealthDataType.WORKOUT, 'com.coros.app',       12, 13, 56.0);
      final result = svc.deduplicateByPriority([gWorkout, cWorkout]);
      expect(result.length, 2);
    });
  });
}
