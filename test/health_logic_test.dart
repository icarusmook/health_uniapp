import 'package:flutter_test/flutter_test.dart';
import 'package:health_uniapp/models/aggregated_data.dart';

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
}
