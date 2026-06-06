// 집계 데이터 모델과 운동명 생성 헬퍼 — HealthRecord 리스트를 UI용 구조로 변환
// 헬퍼 함수도 여기에 위치 (모델과 긴밀히 결합)

// ── 수면 요약 (Galaxy Watch 전용) ───────────────────────────────────

class SleepSummary {
  final Duration total;
  final Duration deep;
  final Duration rem;

  const SleepSummary({
    required this.total,
    required this.deep,
    required this.rem,
  });
}

// ── 단일 운동 세션 ─────────────────────────────────────────────────

class WorkoutSession {
  final int exerciseType;       // Health Connect ExerciseSessionRecord 타입 코드
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;      // 이동 거리 (km)
  final double calories;        // 소모 칼로리 (kcal)
  final double avgHeartRate;    // 평균 심박수 (bpm)
  final String deviceName;      // 출처 기기 ('Galaxy Watch' | 'COROS')

  const WorkoutSession({
    required this.exerciseType,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.calories,
    required this.avgHeartRate,
    required this.deviceName,
  });

  // 운동 시간 계산
  Duration get duration => endTime.difference(startTime);

  // "5'42"" 형식 km당 페이스 (거리 0이면 '—')
  String get paceString {
    if (distanceKm <= 0 || duration.inSeconds <= 0) return '—';
    return _formatPace(duration.inSeconds / distanceKm);
  }

  // 운동 이름 자동 생성 (시간대 + 종목, 예: "저녁 러닝")
  String get name => buildExerciseName(startTime, exerciseType);

  // deviceName이 원시 패키지명일 수 있으므로 패턴 매칭으로 기기 판별
  bool get isGalaxyWatch {
    final n = deviceName.toLowerCase();
    return n == 'galaxy watch' || n.contains('samsung') || n.contains('shealth');
  }

  bool get isCoros {
    final n = deviceName.toLowerCase();
    return n == 'coros' || n.contains('coros');
  }

  // 카드 표시용 기기명 (미식별 시 원본 그대로)
  String get displayDeviceName {
    if (isGalaxyWatch) return 'Galaxy Watch';
    if (isCoros) return 'COROS';
    return deviceName;
  }
}

// ── 오늘 전체 요약 (홈 화면용) ─────────────────────────────────────

class TodaySummary {
  final int steps;              // 총 걸음수 합계
  final int galaxySteps;        // Galaxy Watch 걸음수
  final int corosSteps;         // COROS 걸음수
  final double distanceKm;      // 총 이동 거리 합계 (km)
  final double galaxyDistanceKm; // Galaxy Watch 거리 (km)
  final double corosDistanceKm;  // COROS 거리 (km)
  final double calories;        // 총 소모 칼로리 (kcal)
  final double avgHeartRate;    // 평균 심박수 (bpm)
  final double spo2;            // 혈중산소포화도 % (Galaxy Watch 주)
  final SleepSummary? sleep;    // 수면 요약 (없으면 null)
  final List<WorkoutSession> workouts; // 오늘 운동 세션 목록

  const TodaySummary({
    this.steps = 0,
    this.galaxySteps = 0,
    this.corosSteps = 0,
    this.distanceKm = 0,
    this.galaxyDistanceKm = 0,
    this.corosDistanceKm = 0,
    this.calories = 0,
    this.avgHeartRate = 0,
    this.spo2 = 0,
    this.sleep,
    this.workouts = const [],
  });

  // COROS 러닝 세션 기준 평균 페이스 문자열
  String get avgPace {
    // COROS 기기에서 기록한 거리 있는 세션만 필터링
    final runs = workouts
        .where((w) => w.deviceName == 'COROS' && w.distanceKm > 0)
        .toList();
    if (runs.isEmpty) return '—';

    final totalSec = runs.fold(0, (s, w) => s + w.duration.inSeconds);
    final totalKm = runs.fold(0.0, (s, w) => s + w.distanceKm);
    if (totalKm <= 0) return '—';

    return _formatPace(totalSec / totalKm);
  }
}

// ── 타임라인 이벤트 (화면 3 — 하루 타임라인용) ──────────────────────

// 타임라인 이벤트 종류
enum TimelineEventType { sleep, watchSwap, workout, heartRate, spo2 }

// 타임라인 단일 이벤트
class TimelineEvent {
  final DateTime time;
  final TimelineEventType type;
  final String label;
  final String device;          // 출처 기기
  final Map<String, dynamic> data; // 종류별 추가 데이터

  const TimelineEvent({
    required this.time,
    required this.type,
    required this.label,
    required this.device,
    this.data = const {},
  });
}

// ── 운동명 생성 헬퍼 (CLAUDE.md 규칙) ──────────────────────────────

/// 시간(0~23)을 한국어 시간대 이름으로 변환
String getTimePeriod(int hour) {
  if (hour >= 5 && hour < 7) return '새벽';
  if (hour >= 7 && hour < 10) return '아침';
  if (hour >= 10 && hour < 11) return '오전';
  if (hour >= 11 && hour < 13) return '점심';
  if (hour >= 13 && hour < 17) return '오후';
  if (hour >= 17 && hour < 20) return '저녁';
  if (hour >= 20 && hour < 24) return '밤';
  return '심야'; // 0~4시
}

// Health Connect ExerciseSessionRecord.EXERCISE_TYPE_* 상수 매핑
const Map<int, String> _exerciseNames = {
  56: '러닝',
  79: '산책',
  8: '자전거',
  74: '수영',
  80: '근력 운동',
  37: '하이킹',
};

/// exerciseType 코드를 한국어 종목명으로 변환 (미등록 타입은 '운동' 반환)
String getExerciseName(int type) => _exerciseNames[type] ?? '운동';

/// 시작 시간과 운동 타입으로 최종 운동 이름 생성 (예: "저녁 러닝", "점심 산책")
String buildExerciseName(DateTime start, int type) =>
    '${getTimePeriod(start.hour)} ${getExerciseName(type)}';

// 페이스 포맷 헬퍼 — secPerKm를 "M'SS"" 형식 문자열로 변환
String _formatPace(double secPerKm) {
  final min = (secPerKm ~/ 60).toString();
  final sec = (secPerKm.toInt() % 60).toString().padLeft(2, '0');
  return "$min'$sec\"";
}
