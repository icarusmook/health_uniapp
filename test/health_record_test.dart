import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_uniapp/models/health_data.dart';

void main() {
  // HealthRecord 생성 헬퍼
  HealthRecord makeRecord(String sourceApp) => HealthRecord(
        type: HealthDataType.STEPS,
        value: 1000.0,
        unit: 'steps',
        dateFrom: DateTime(2026, 6, 6, 8, 0),
        dateTo: DateTime(2026, 6, 6, 9, 0),
        sourceApp: sourceApp,
      );

  test('Samsung Health 출처는 Galaxy Watch로 표시', () {
    final record = makeRecord('com.samsung.health');
    expect(record.deviceName, 'Galaxy Watch');
  });

  test('COROS 출처는 COROS로 표시', () {
    final record = makeRecord('com.coros.coros');
    expect(record.deviceName, 'COROS');
  });

  test('알 수 없는 출처는 sourceApp 그대로 반환', () {
    final record = makeRecord('com.unknown.app');
    expect(record.deviceName, 'com.unknown.app');
  });

  test('toString에 기기명과 값이 포함됨', () {
    final record = makeRecord('com.samsung.health');
    expect(record.toString(), contains('Galaxy Watch'));
    expect(record.toString(), contains('1000.0'));
  });
}
