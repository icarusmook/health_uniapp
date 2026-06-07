import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import '../models/aggregated_data.dart';
import '../models/health_data.dart';

/// Android Health Connect 연동 전담 서비스 (싱글톤)
class HealthService {
  static final HealthService _instance = HealthService._internal();
  factory HealthService() => _instance;
  HealthService._internal();

  final Health _health = Health();

  // 동시 권한 요청 방지 — 첫 번째 요청이 진행 중이면 완료까지 대기
  bool _permissionRequestInProgress = false;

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
    HealthDataType.DISTANCE_DELTA, // 운동 거리(m) 집계용 추가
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

  /// 현재 권한이 모두 허용되어 있는지 확인 (런처 불필요 — HC SDK 직접 조회)
  Future<bool> checkPermissions() async {
    return await _health.hasPermissions(_types) ?? false;
  }

  /// 권한 요청 팝업 실행 — 동시에 여러 화면에서 호출해도 다이얼로그는 한 번만 표시
  Future<bool> requestPermissions() async {
    if (_permissionRequestInProgress) {
      // 다른 요청이 진행 중이면 권한 부여 여부만 확인해서 반환
      return await _health.hasPermissions(_types) ?? false;
    }
    _permissionRequestInProgress = true;
    try {
      return await _health.requestAuthorization(_types);
    } finally {
      _permissionRequestInProgress = false;
    }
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
      final records = points.map(_toHealthRecord).toList();

      // DEBUG: sourceApp 종류 확인 (ASCII 전용 출력으로 인코딩 깨짐 방지)
      if (kDebugMode) {
        final byType = <String, Set<String>>{};
        for (final r in records) {
          byType.putIfAbsent(r.type.name, () => {}).add(r.sourceApp);
        }
        for (final e in byType.entries) {
          final cnt = records.where((r) => r.type.name == e.key).length;
          debugPrint('[SRC] ${e.key}($cnt): ${e.value.join(' | ')}');
        }
        // WORKOUT sourceApp 별도 출력 (기기 구분 확인용)
        for (final r in records.where((r) => r.type == HealthDataType.WORKOUT)) {
          debugPrint('[WRK] src=${r.sourceApp} dev=${r.deviceName}');
        }
        // STEPS 첫 레코드 sourceApp 출력
        final firstStep = records.where((r) => r.type == HealthDataType.STEPS).firstOrNull;
        if (firstStep != null) {
          debugPrint('[STP] src=${firstStep.sourceApp} dev=${firstStep.deviceName}');
        }
      }

      return records;
    } catch (e) {
      // Health Connect 크래시 또는 권한 취소 시 조용히 빈 목록 반환
      debugPrint('[HealthService] fetchTodayData 오류: $e');
      return [];
    }
  }

  /// HealthDataPoint → HealthRecord 변환
  /// - NumericHealthValue: numericValue 추출
  /// - WorkoutHealthValue: 운동 타입 코드 + 내장 칼로리/거리 추출
  HealthRecord _toHealthRecord(HealthDataPoint p) {
    double value = 0.0;
    double workoutCalories = 0.0;
    double workoutDistanceM = 0.0;

    if (p.value is NumericHealthValue) {
      value = (p.value as NumericHealthValue).numericValue.toDouble();
    } else if (p.value is WorkoutHealthValue) {
      final w = p.value as WorkoutHealthValue;
      // HealthWorkoutActivityType → Health Connect 정수 코드로 역변환
      value = _workoutTypeToCode(w.workoutActivityType).toDouble();
      // WorkoutHealthValue에 내장된 칼로리·거리 추출 (없으면 0 → 시간 창 집계로 폴백)
      workoutCalories = (w.totalEnergyBurned ?? 0).toDouble();
      workoutDistanceM = (w.totalDistance ?? 0).toDouble();
    }

    return HealthRecord(
      type: p.type,
      value: value,
      unit: p.unit.name,
      dateFrom: p.dateFrom,
      dateTo: p.dateTo,
      // health 12.x: source_id는 항상 "" — 실제 패키지명은 sourceName에 있음
      sourceApp: p.sourceName,
      workoutCalories: workoutCalories,
      workoutDistanceM: workoutDistanceM,
    );
  }

  /// HealthWorkoutActivityType enum → Health Connect 정수 코드 (ExerciseSessionRecord.EXERCISE_TYPE_*)
  static int _workoutTypeToCode(HealthWorkoutActivityType type) {
    switch (type) {
      case HealthWorkoutActivityType.BIKING:
        return 8;
      case HealthWorkoutActivityType.HIKING:
        return 37;
      case HealthWorkoutActivityType.RUNNING:
        return 56;
      case HealthWorkoutActivityType.SWIMMING_OPEN_WATER:
        return 74;
      case HealthWorkoutActivityType.STRENGTH_TRAINING:
        return 80;
      case HealthWorkoutActivityType.WALKING:
        return 79;
      default:
        return 0;
    }
  }

  // 기기명 패턴 판별 헬퍼 — deviceName이 원시 패키지명일 때도 처리 (외부에서도 사용 가능)
  static bool isGalaxyDevice(String deviceName) {
    final n = deviceName.toLowerCase();
    return n == 'galaxy watch' || n.contains('samsung') || n.contains('shealth');
  }

  static bool isCorosDevice(String deviceName) {
    final n = deviceName.toLowerCase();
    return n == 'coros' || n.contains('coros');
  }

  /// 오늘 데이터의 타입별 고유 소스 앱 패키지명 반환 (설정 화면 디버그용)
  Future<Map<String, Set<String>>> fetchDebugSourceApps() async {
    final records = await fetchTodayData();
    final result = <String, Set<String>>{};
    for (final r in records) {
      result.putIfAbsent(r.type.name, () => <String>{})
          .add('${r.sourceApp} → ${r.deviceName}');
    }
    return result;
  }

  /// 같은 기기+타입 그룹 내 포함 관계 중복 제거
  /// — 삼성헬스가 동일 데이터를 "5분 단위 + 30분 집계"처럼 이중 기록할 때 작은 구간 제거
  /// — 구간 길이 내림차순 정렬 후, 이미 보관된 큰 구간에 완전히 포함되는 레코드는 버림
  List<HealthRecord> _removeContainedRecords(List<HealthRecord> records) {
    if (records.length <= 1) return records;

    // 구간 길이 내림차순 → 동일 길이면 값 내림차순 (큰 값 우선 보존)
    final sorted = [...records]..sort((a, b) {
      final durA = a.dateTo.difference(a.dateFrom).inSeconds;
      final durB = b.dateTo.difference(b.dateFrom).inSeconds;
      if (durB != durA) return durB.compareTo(durA);
      return b.value.compareTo(a.value);
    });

    final kept = <HealthRecord>[];
    for (final r in sorted) {
      // 이미 보관한 레코드가 r을 완전히 포함하면 r은 이중 집계 대상 → 제거
      final isContained = kept.any((k) =>
          !k.dateFrom.isAfter(r.dateFrom) && !k.dateTo.isBefore(r.dateTo));
      if (!isContained) kept.add(r);
    }
    return kept;
  }

  /// 기기 우선순위 중복 제거 — 동일 타입·겹치는 시간대에 Galaxy와 COROS가 모두 있으면
  /// Galaxy 유지, COROS 제거. WORKOUT은 양쪽 모두 유지(운동 화면에서 출처 명시).
  List<HealthRecord> deduplicateByPriority(List<HealthRecord> records) {
    // WORKOUT은 별도 처리 — 두 기기 데이터 모두 보존
    final workouts = records.where((r) => r.type == HealthDataType.WORKOUT).toList();
    final others   = records.where((r) => r.type != HealthDataType.WORKOUT).toList();

    // 타입별로 레코드를 묶어 기기 우선순위 적용
    final byType = <HealthDataType, List<HealthRecord>>{};
    for (final r in others) {
      byType.putIfAbsent(r.type, () => []).add(r);
    }

    final result = <HealthRecord>[];
    for (final typeRecords in byType.values) {
      // 같은 기기 내 포함 관계 중복 먼저 제거 (삼성헬스 이중 집계 방지)
      final galaxy = _removeContainedRecords(
          typeRecords.where((r) => isGalaxyDevice(r.deviceName)).toList());
      final coros  = _removeContainedRecords(
          typeRecords.where((r) => isCorosDevice(r.deviceName)).toList());
      final other  = typeRecords
          .where((r) => !isGalaxyDevice(r.deviceName) && !isCorosDevice(r.deviceName))
          .toList();

      // Galaxy 레코드 전부 유지
      result.addAll(galaxy);

      // COROS·기타 기기 레코드 중 Galaxy와 시간대가 겹치지 않는 것만 추가
      // — 폰 내장 만보계(com.google.android.gms 등)가 독립적으로 Health Connect에
      //   기록하면 Galaxy 데이터와 이중 집계되므로 COROS와 동일하게 처리
      for (final c in [...coros, ..._removeContainedRecords(other)]) {
        final overlaps = galaxy.any(
          (g) => g.dateFrom.isBefore(c.dateTo) && g.dateTo.isAfter(c.dateFrom),
        );
        if (!overlaps) result.add(c);
      }
    }

    // WORKOUT은 항상 유지 (출처 구분 표시 목적)
    return [...result, ...workouts];
  }

  /// HealthRecord 리스트 → TodaySummary 집계
  TodaySummary aggregateToday(List<HealthRecord> records) {
    // DEBUG: dedup 전 원본 TOTAL_CALORIES_BURNED 전체 확인
    if (kDebugMode) {
      final rawCal = records
          .where((r) => r.type == HealthDataType.TOTAL_CALORIES_BURNED)
          .toList();
      final rawSum = rawCal.fold(0.0, (s, r) => s + r.value);
      debugPrint('[RAW] TOTAL_CALORIES_BURNED: ${rawCal.length}건 = ${rawSum.toStringAsFixed(0)}kcal');
      for (final r in rawCal) {
        final dur = r.dateTo.difference(r.dateFrom).inMinutes;
        debugPrint('[RAW]   ${r.deviceName} ${r.dateFrom.hour}:${r.dateFrom.minute.toString().padLeft(2,'0')}~${r.dateTo.hour}:${r.dateTo.minute.toString().padLeft(2,'0')} (${dur}min) = ${r.value.toStringAsFixed(0)}kcal');
      }
    }

    final d = deduplicateByPriority(records);

    // Galaxy 걸음수 — dedup 결과에서 집계 (폰 만보계 이중 집계 방지 적용됨)
    final galaxySteps = d
        .where((r) => r.type == HealthDataType.STEPS && isGalaxyDevice(r.deviceName))
        .fold(0, (s, r) => s + r.value.toInt());
    // COROS 걸음수 — 원본 records에서 COROS 내부 중복만 제거 후 별도 집계
    // 삼성헬스가 STEPS를 [00:00~23:59] 전일 구간으로 기록하면 dedup에서
    // COROS 구간([14:00~22:00])이 "겹침"으로 판단돼 제거되는 문제 방지
    final corosSteps = _removeContainedRecords(
            records.where((r) => r.type == HealthDataType.STEPS && isCorosDevice(r.deviceName)).toList())
        .fold(0, (s, r) => s + r.value.toInt());
    final steps = galaxySteps + corosSteps;

    // 칼로리 — 삼성헬스는 TOTAL_CALORIES_BURNED에 기록하므로 우선 사용
    // TOTAL_CALORIES_BURNED가 없는 기기(일부 COROS 등)는 ACTIVE_ENERGY_BURNED로 폴백
    var calories = d
        .where((r) => r.type == HealthDataType.TOTAL_CALORIES_BURNED)
        .fold(0.0, (s, r) => s + r.value);
    if (calories == 0) {
      calories = d
          .where((r) => r.type == HealthDataType.ACTIVE_ENERGY_BURNED)
          .fold(0.0, (s, r) => s + r.value);
    }

    // 평균 심박수 계산
    final hrList = d.where((r) => r.type == HealthDataType.HEART_RATE).toList();
    final avgHr = hrList.isEmpty
        ? 0.0
        : hrList.fold(0.0, (s, r) => s + r.value) / hrList.length;

    // 가장 최근 SpO2 값 (Galaxy Watch 전용)
    final spo2List = d
        .where((r) => r.type == HealthDataType.BLOOD_OXYGEN)
        .toList()
      ..sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
    final spo2 = spo2List.isEmpty ? 0.0 : spo2List.first.value;

    // 수면 타입별 분 단위 합산 헬퍼
    int sleepMin(HealthDataType t) => d
        .where((r) => r.type == t)
        .fold(0, (s, r) => s + r.dateTo.difference(r.dateFrom).inMinutes);

    final totalSleep = sleepMin(HealthDataType.SLEEP_ASLEEP);
    final sleep = totalSleep > 0
        ? SleepSummary(
            total: Duration(minutes: totalSleep),
            deep:  Duration(minutes: sleepMin(HealthDataType.SLEEP_DEEP)),
            rem:   Duration(minutes: sleepMin(HealthDataType.SLEEP_REM)),
          )
        : null;

    // Galaxy 거리 — dedup 결과에서 집계
    final galaxyDistKm = d
            .where((r) => r.type == HealthDataType.DISTANCE_DELTA && isGalaxyDevice(r.deviceName))
            .fold(0.0, (s, r) => s + r.value) /
        1000;
    // COROS 거리 — STEPS와 동일한 이유로 원본에서 별도 집계
    final corosDistKm = _removeContainedRecords(
                records.where((r) => r.type == HealthDataType.DISTANCE_DELTA && isCorosDevice(r.deviceName)).toList())
            .fold(0.0, (s, r) => s + r.value) /
        1000;
    final distanceKm = galaxyDistKm + corosDistKm;

    // WORKOUT 레코드별 운동 세션 생성
    // 칼로리·거리: WorkoutHealthValue 내장값 우선, 없으면 시간 창 내 레코드 합산
    final workoutRecords = d.where((r) => r.type == HealthDataType.WORKOUT).toList();
    final workouts = workoutRecords.map((w) {
      double sumDist = 0;
      double sumCal  = 0;
      final hrInWindow = <double>[];

      for (final r in d) {
        final inWindow = r.dateFrom.isBefore(w.dateTo) && r.dateTo.isAfter(w.dateFrom);
        if (!inWindow) continue;
        if (r.type == HealthDataType.DISTANCE_DELTA) sumDist += r.value;
        // windowed 칼로리: ACTIVE_ENERGY_BURNED + TOTAL_CALORIES_BURNED 모두 시도
        if (r.type == HealthDataType.ACTIVE_ENERGY_BURNED ||
            r.type == HealthDataType.TOTAL_CALORIES_BURNED) {
          sumCal += r.value;
        }
        if (r.type == HealthDataType.HEART_RATE) hrInWindow.add(r.value);
      }

      // WorkoutHealthValue 내장값 우선 (없으면 시간 창 합산값 사용)
      final finalCal  = w.workoutCalories > 0 ? w.workoutCalories : sumCal;
      final finalDist = w.workoutDistanceM > 0 ? w.workoutDistanceM : sumDist;

      return WorkoutSession(
        exerciseType: w.value.toInt(),
        startTime:    w.dateFrom,
        endTime:      w.dateTo,
        distanceKm:   finalDist / 1000,
        calories:     finalCal,
        avgHeartRate: hrInWindow.isEmpty
            ? 0.0
            : hrInWindow.fold(0.0, (s, v) => s + v) / hrInWindow.length,
        deviceName: w.deviceName,
      );
    }).toList();

    final summary = TodaySummary(
      steps:            steps,
      galaxySteps:      galaxySteps,
      corosSteps:       corosSteps,
      distanceKm:       distanceKm,
      galaxyDistanceKm: galaxyDistKm,
      corosDistanceKm:  corosDistKm,
      calories:         calories,
      avgHeartRate:     avgHr,
      spo2:             spo2,
      sleep:            sleep,
      workouts:         workouts,
    );

    // DEBUG: 칼로리 소스 상세 로그
    if (kDebugMode) {
      // Galaxy TOTAL_CALORIES_BURNED
      final gTotalCal = d
          .where((r) => r.type == HealthDataType.TOTAL_CALORIES_BURNED && isGalaxyDevice(r.deviceName))
          .toList();
      final gTotalCalSum = gTotalCal.fold(0.0, (s, r) => s + r.value);
      debugPrint('[CAL] Galaxy TOTAL_CALORIES_BURNED: ${gTotalCal.length}건 = ${gTotalCalSum.toStringAsFixed(0)}kcal');
      for (final r in gTotalCal) {
        debugPrint('[CAL]   ${r.dateFrom.hour}:${r.dateFrom.minute.toString().padLeft(2,'0')}~${r.dateTo.hour}:${r.dateTo.minute.toString().padLeft(2,'0')} = ${r.value.toStringAsFixed(0)}kcal');
      }

      // Galaxy ACTIVE_ENERGY_BURNED
      final gActiveCal = d
          .where((r) => r.type == HealthDataType.ACTIVE_ENERGY_BURNED && isGalaxyDevice(r.deviceName))
          .toList();
      final gActiveCalSum = gActiveCal.fold(0.0, (s, r) => s + r.value);
      debugPrint('[CAL] Galaxy ACTIVE_ENERGY_BURNED: ${gActiveCal.length}건 = ${gActiveCalSum.toStringAsFixed(0)}kcal');

      // COROS WORKOUT 세션 칼로리
      final corosWorkouts = workouts.where((w) => w.isCoros).toList();
      final corosWorkoutCalSum = corosWorkouts.fold(0.0, (s, w) => s + w.calories);
      debugPrint('[CAL] COROS WORKOUT 세션: ${corosWorkouts.length}건 = ${corosWorkoutCalSum.toStringAsFixed(0)}kcal');
      for (final w in corosWorkouts) {
        // workoutCalories 확인을 위해 원본 WORKOUT 레코드도 출력
        final raw = d.where((r) =>
            r.type == HealthDataType.WORKOUT &&
            isCorosDevice(r.deviceName) &&
            r.dateFrom == w.startTime).firstOrNull;
        debugPrint('[CAL]   ${w.name} ${w.startTime.hour}:${w.startTime.minute.toString().padLeft(2,'0')} calories=${w.calories.toStringAsFixed(0)} workoutCalories=${raw?.workoutCalories.toStringAsFixed(0) ?? '?'}');
      }
    }

    // DEBUG: 집계 결과 로그
    if (kDebugMode) {
      debugPrint('[AGG] 걸음수=$steps (Galaxy=$galaxySteps, COROS=$corosSteps)');
      debugPrint('[AGG] 거리=${distanceKm.toStringAsFixed(2)}km (G=${galaxyDistKm.toStringAsFixed(2)}, C=${corosDistKm.toStringAsFixed(2)})');
      debugPrint('[AGG] 칼로리=${calories.toStringAsFixed(0)}kcal, 심박=${avgHr.toStringAsFixed(0)}bpm, SpO2=${spo2.toStringAsFixed(0)}%');
      debugPrint('[AGG] 운동=${workouts.length}건: ${workouts.map((w) => '${w.displayDeviceName}/${w.name}').join(', ')}');
    }

    return summary;
  }

  /// 최근 7일 일별 운동 세션 맵 반환 (key: 0=6일전 ~ 6=오늘)
  Future<Map<int, List<WorkoutSession>>> fetchWeekWorkouts() async {
    try {
      final now      = DateTime.now();
      final startDay = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6)); // 7일 전 자정

      final points = await _health.getHealthDataFromTypes(
        startTime: startDay,
        endTime:   now,
        types:     _types,
      );
      final records = points.map(_toHealthRecord).toList();

      // 일별로 분리해 각 날의 운동 세션 집계 (0=6일 전, 6=오늘)
      final result = <int, List<WorkoutSession>>{};
      for (int d = 0; d <= 6; d++) {
        final dayStart = startDay.add(Duration(days: d));
        final dayEnd   = dayStart.add(const Duration(days: 1));
        final dayRecs  = records
            .where((r) => !r.dateFrom.isBefore(dayStart) && r.dateFrom.isBefore(dayEnd))
            .toList();
        result[d] = aggregateToday(dayRecs).workouts;
      }
      return result;
    } catch (e) {
      debugPrint('[HealthService] fetchWeekWorkouts 오류: $e');
      return {};
    }
  }

  /// HealthRecord 리스트 → 시간순 타임라인 이벤트 목록
  /// 수면 종료, 운동, 심박(시간당 1건), 워치 교체 이벤트 포함
  List<TimelineEvent> buildTimeline(List<HealthRecord> records) {
    final events = <TimelineEvent>[];
    final sorted = [...records]..sort((a, b) => a.dateFrom.compareTo(b.dateFrom));

    // 수면 종료 이벤트 — 수면 레코드의 endTime을 이벤트 시각으로 사용
    for (final r in sorted.where((r) => r.type == HealthDataType.SLEEP_ASLEEP)) {
      events.add(TimelineEvent(
        time:   r.dateTo,
        type:   TimelineEventType.sleep,
        label:  '수면 종료',
        device: r.deviceName,
        data:   {'durationMin': r.dateTo.difference(r.dateFrom).inMinutes},
      ));
    }

    // 운동 이벤트 — 시작 시각 기준으로 삽입
    for (final r in sorted.where((r) => r.type == HealthDataType.WORKOUT)) {
      events.add(TimelineEvent(
        time:   r.dateFrom,
        type:   TimelineEventType.workout,
        label:  buildExerciseName(r.dateFrom, r.value.toInt()),
        device: r.deviceName,
        data:   {'exerciseType': r.value.toInt(), 'endTime': r.dateTo},
      ));
    }

    // 심박 이벤트 — 시간당 마지막 1건만 표시 (표시 밀도 조절)
    // 키: "day:hour" 복합 문자열 — hour 단독 사용 시 복수 날 데이터가 서로 덮어쓰는 버그 방지
    final hrByHour = <String, HealthRecord>{};
    for (final r in sorted.where((r) => r.type == HealthDataType.HEART_RATE)) {
      hrByHour['${r.dateFrom.day}:${r.dateFrom.hour}'] = r; // 같은 날·시간대 레코드는 나중 것으로 덮어쓰기
    }
    for (final r in hrByHour.values) {
      events.add(TimelineEvent(
        time:   r.dateFrom,
        type:   TimelineEventType.heartRate,
        label:  '심박 측정',
        device: r.deviceName,
        data:   {'bpm': r.value.toInt()},
      ));
    }

    // SpO2 이벤트 — 시간당 마지막 1건만 (표시 밀도 조절, 심박수와 동일 방식)
    final spo2ByHour = <String, HealthRecord>{};
    for (final r in sorted.where((r) => r.type == HealthDataType.BLOOD_OXYGEN)) {
      spo2ByHour['${r.dateFrom.day}:${r.dateFrom.hour}'] = r;
    }
    for (final r in spo2ByHour.values) {
      events.add(TimelineEvent(
        time:   r.dateFrom,
        type:   TimelineEventType.spo2,
        label:  'SpO2 측정',
        device: r.deviceName,
        data:   {'pct': r.value.toStringAsFixed(0)},
      ));
    }

    // 워치 교체 이벤트 — 인접 레코드 기기가 달라지는 순간 삽입
    // 30분 이상 간격이 있어야 진짜 교체로 판단 (짧은 시간 내 중복 이벤트 방지)
    String prevDevice = '';
    DateTime? prevTime;
    for (final r in sorted) {
      final dev = r.deviceName;
      if (prevDevice.isNotEmpty &&
          prevDevice != dev &&
          (isGalaxyDevice(dev) || isCorosDevice(dev)) &&
          prevTime != null &&
          r.dateFrom.difference(prevTime).inMinutes > 30) {
        events.add(TimelineEvent(
          time:   r.dateFrom,
          type:   TimelineEventType.watchSwap,
          label:  '워치 교체',
          device: dev,
          data:   {'from': prevDevice, 'to': dev},
        ));
      }
      // Galaxy Watch 또는 COROS 기기만 교체 추적 대상으로 사용
      if (isGalaxyDevice(dev) || isCorosDevice(dev)) {
        prevDevice = dev;
        prevTime = r.dateFrom;
      }
    }

    // 시간 오름차순으로 최종 정렬
    events.sort((a, b) => a.time.compareTo(b.time));
    return events;
  }
}
