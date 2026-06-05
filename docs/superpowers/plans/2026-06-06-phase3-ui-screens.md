# Phase 3 UI 화면 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Health Connect 데이터를 시각화하는 4탭 Flutter 앱(홈/운동/타임라인/설정)을 완성한다.

**Architecture:** `HealthService` 싱글톤이 데이터를 집계하고, 각 화면은 독립 `StatefulWidget`으로 서비스를 주입받아 렌더링한다. `deduplicateByPriority()`로 동일 시간대 중복 레코드 발생 시 Galaxy Watch를 COROS보다 우선한다.

**Tech Stack:** Flutter 3.x, health 12.2.1, fl_chart ^0.69.0, intl ^0.20.0, CustomPaint (24h 도넛 차트)

---

### 파일 구조 (신규 생성 / 수정)

```
lib/
  main.dart                        ← MODIFY: MainScreen + 4탭 NavigationBar로 교체
  models/
    health_data.dart               ← UNCHANGED
    aggregated_data.dart           ← CREATE: TodaySummary, WorkoutSession, SleepSummary, TimelineEvent + 운동명 헬퍼
  services/
    health_service.dart            ← MODIFY: deduplicateByPriority, aggregateToday, fetchWeekWorkouts, buildTimeline 추가
  screens/
    home_screen.dart               ← CREATE
    workout_screen.dart            ← CREATE
    timeline_screen.dart           ← CREATE
    settings_screen.dart           ← CREATE
  widgets/
    device_legend.dart             ← CREATE
    metric_card.dart               ← CREATE
    calorie_ring_chart.dart        ← CREATE (fl_chart PieChart)
    sleep_card.dart                ← CREATE
    weekly_bar_chart.dart          ← CREATE (fl_chart BarChart)
    workout_card.dart              ← CREATE
    timeline_event_tile.dart       ← CREATE
    donut_timeline_chart.dart      ← CREATE (CustomPaint)
test/
  health_logic_test.dart           ← CREATE: 순수 로직 단위 테스트
  widget_test.dart                 ← MODIFY: MyApp 참조 제거
```

---

### Task 1: 의존성 추가 + 4탭 Scaffold

**Files:**
- Modify: `pubspec.yaml`
- Modify: `lib/main.dart`
- Create: `lib/screens/home_screen.dart`
- Create: `lib/screens/workout_screen.dart`
- Create: `lib/screens/timeline_screen.dart`
- Create: `lib/screens/settings_screen.dart`

- [ ] **Step 1: pubspec.yaml에 fl_chart, intl 추가**

`pubspec.yaml`의 `dependencies:` 섹션을 아래로 교체:
```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  health: ^12.0.0
  url_launcher: ^6.0.0
  fl_chart: ^0.69.0
  intl: ^0.20.0
```

- [ ] **Step 2: 4개 빈 화면 파일 생성**

`lib/screens/home_screen.dart` 생성:
```dart
import 'package:flutter/material.dart';
import '../services/health_service.dart';

class HomeScreen extends StatefulWidget {
  final HealthService service;
  const HomeScreen({super.key, required this.service});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('홈'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('홈 화면 (준비 중)')),
    );
  }
}
```

`lib/screens/workout_screen.dart` 생성:
```dart
import 'package:flutter/material.dart';
import '../services/health_service.dart';

class WorkoutScreen extends StatefulWidget {
  final HealthService service;
  const WorkoutScreen({super.key, required this.service});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('운동 기록'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('운동 기록 화면 (준비 중)')),
    );
  }
}
```

`lib/screens/timeline_screen.dart` 생성:
```dart
import 'package:flutter/material.dart';
import '../services/health_service.dart';

class TimelineScreen extends StatefulWidget {
  final HealthService service;
  const TimelineScreen({super.key, required this.service});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('하루 타임라인'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('타임라인 화면 (준비 중)')),
    );
  }
}
```

`lib/screens/settings_screen.dart` 생성:
```dart
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text('설정 화면 (준비 중)', style: TextStyle(color: Colors.grey)),
      ),
    );
  }
}
```

- [ ] **Step 3: lib/main.dart 전체 교체 (4탭 NavigationBar)**

```dart
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/health_service.dart';
import 'screens/home_screen.dart';
import 'screens/workout_screen.dart';
import 'screens/timeline_screen.dart';
import 'screens/settings_screen.dart';

// 한국어 날짜 포맷 초기화 후 앱 실행
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko', null);
  runApp(const HealthApp());
}

class HealthApp extends StatelessWidget {
  const HealthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Health Unify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF378ADD)),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

// 4탭 메인 화면 — IndexedStack으로 탭 전환 시 화면 상태 유지
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final HealthService _service = HealthService();
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(service: _service),
      WorkoutScreen(service: _service),
      TimelineScreen(service: _service),
      const SettingsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        indicatorColor: const Color(0xFF378ADD).withValues(alpha: 0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: '운동',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline),
            label: '타임라인',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '설정',
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: 패키지 설치 및 빌드 확인**

```bash
flutter pub get
flutter run
```

Expected: 4탭 NavigationBar가 하단에 표시되고, 각 탭 전환 시 "준비 중" 텍스트 화면 나타남

- [ ] **Step 5: 커밋**

```bash
git add pubspec.yaml lib/main.dart lib/screens/
git commit -m "feat: 4탭 NavigationBar 스캐폴드 + 빈 화면 생성"
```

---

### Task 2: 집계 데이터 모델 + 운동명 헬퍼

**Files:**
- Create: `lib/models/aggregated_data.dart`
- Create: `test/health_logic_test.dart`

- [ ] **Step 1: 단위 테스트 먼저 작성 (실패 확인용)**

`test/health_logic_test.dart` 생성:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:health_uniapp/models/aggregated_data.dart';

void main() {
  group('getTimePeriod', () {
    test('0시 → 심야', () => expect(getTimePeriod(0), '심야'));
    test('4시 → 심야', () => expect(getTimePeriod(4), '심야'));
    test('5시 → 새벽', () => expect(getTimePeriod(5), '새벽'));
    test('9시 → 아침', () => expect(getTimePeriod(9), '아침'));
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
```

- [ ] **Step 2: 테스트 실행 (실패 확인)**

```bash
flutter test test/health_logic_test.dart
```

Expected: FAIL — `aggregated_data.dart`가 아직 없으므로 import 오류 발생

- [ ] **Step 3: lib/models/aggregated_data.dart 작성**

```dart
// 집계 데이터 모델과 운동명 생성 헬퍼 — HealthRecord 리스트를 UI용 구조로 변환
// 헬퍼 함수도 여기에 위치 (모델과 긴밀히 결합)

// 수면 요약 (Galaxy Watch 전용)
class SleepSummary {
  final Duration total;
  final Duration deep;
  final Duration rem;
  const SleepSummary({required this.total, required this.deep, required this.rem});
}

// 단일 운동 세션
class WorkoutSession {
  final int exerciseType;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;
  final double calories;
  final double avgHeartRate;
  final String deviceName;

  const WorkoutSession({
    required this.exerciseType,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.calories,
    required this.avgHeartRate,
    required this.deviceName,
  });

  Duration get duration => endTime.difference(startTime);

  // "5'42"" 형식 km당 페이스 (거리 0이면 '—')
  String get paceString {
    if (distanceKm <= 0 || duration.inSeconds <= 0) return '—';
    final secPerKm = duration.inSeconds / distanceKm;
    final min = (secPerKm ~/ 60).toString();
    final sec = (secPerKm % 60).toInt().toString().padLeft(2, '0');
    return "$min'$sec\"";
  }

  String get name => buildExerciseName(startTime, exerciseType);
}

// 오늘 전체 요약 (홈 화면용)
class TodaySummary {
  final int steps;
  final double distanceKm;
  final double calories;
  final double avgHeartRate;
  final double spo2;
  final SleepSummary? sleep;
  final List<WorkoutSession> workouts;

  const TodaySummary({
    this.steps = 0,
    this.distanceKm = 0,
    this.calories = 0,
    this.avgHeartRate = 0,
    this.spo2 = 0,
    this.sleep,
    this.workouts = const [],
  });

  // COROS 러닝 세션 기준 평균 페이스 문자열
  String get avgPace {
    final runs = workouts.where((w) => w.deviceName == 'COROS' && w.distanceKm > 0).toList();
    if (runs.isEmpty) return '—';
    final totalSec = runs.fold(0, (s, w) => s + w.duration.inSeconds);
    final totalKm = runs.fold(0.0, (s, w) => s + w.distanceKm);
    if (totalKm <= 0) return '—';
    final secPerKm = totalSec / totalKm;
    final min = (secPerKm ~/ 60).toString();
    final sec = (secPerKm % 60).toInt().toString().padLeft(2, '0');
    return "$min'$sec\"";
  }
}

// 타임라인 이벤트 종류
enum TimelineEventType { sleep, watchSwap, workout, heartRate, spo2 }

// 타임라인 단일 이벤트
class TimelineEvent {
  final DateTime time;
  final TimelineEventType type;
  final String label;
  final String device;
  final Map<String, dynamic> data;

  const TimelineEvent({
    required this.time,
    required this.type,
    required this.label,
    required this.device,
    this.data = const {},
  });
}

// ── 운동명 생성 헬퍼 (CLAUDE.md 규칙) ──────────────────────────────

String getTimePeriod(int hour) {
  if (hour >= 5 && hour < 7) return '새벽';
  if (hour >= 7 && hour < 10) return '아침';
  if (hour >= 10 && hour < 11) return '오전';
  if (hour >= 11 && hour < 13) return '점심';
  if (hour >= 13 && hour < 17) return '오후';
  if (hour >= 17 && hour < 20) return '저녁';
  if (hour >= 20 && hour < 24) return '밤';
  return '심야';
}

const Map<int, String> _exerciseNames = {
  56: '러닝',
  79: '산책',
  8: '자전거',
  74: '수영',
  80: '근력 운동',
  37: '하이킹',
};

String getExerciseName(int type) => _exerciseNames[type] ?? '운동';

String buildExerciseName(DateTime start, int type) =>
    '${getTimePeriod(start.hour)} ${getExerciseName(type)}';
```

- [ ] **Step 4: 테스트 실행 (통과 확인)**

```bash
flutter test test/health_logic_test.dart
```

Expected: 모든 테스트 PASS

- [ ] **Step 5: 커밋**

```bash
git add lib/models/aggregated_data.dart test/health_logic_test.dart
git commit -m "feat: 집계 데이터 모델 + 운동명 헬퍼 + 단위 테스트"
```

---

### Task 3: HealthService 확장

**Files:**
- Modify: `lib/services/health_service.dart`
- Modify: `test/health_logic_test.dart`

- [ ] **Step 1: 단위 테스트 추가 (실패 확인용)**

`test/health_logic_test.dart` 파일 상단 import에 추가:
```dart
import 'package:health/health.dart';
import 'package:health_uniapp/models/health_data.dart';
import 'package:health_uniapp/services/health_service.dart';
```

파일 끝 `}` 앞에 새 그룹 추가:
```dart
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
```

- [ ] **Step 2: 테스트 실행 (실패 확인)**

```bash
flutter test test/health_logic_test.dart
```

Expected: FAIL — `deduplicateByPriority` 메서드가 아직 없으므로 컴파일 오류

- [ ] **Step 3: health_service.dart 상단 import에 aggregated_data 추가**

`lib/services/health_service.dart` 파일의 import 섹션에 추가:
```dart
import '../models/aggregated_data.dart';
```

- [ ] **Step 4: _types 리스트에 DISTANCE_DELTA 추가**

`lib/services/health_service.dart`의 `_types` 상수를 아래로 교체:
```dart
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
```

- [ ] **Step 5: HealthService 클래스에 메서드 4개 추가 (기존 fetchTodayData 아래)**

```dart
  /// 기기 우선순위 중복 제거 — 동일 타입·겹치는 시간대에 Galaxy와 COROS가 모두 있으면
  /// Galaxy 유지, COROS 제거. WORKOUT은 양쪽 모두 유지(운동 화면에서 출처 명시).
  List<HealthRecord> deduplicateByPriority(List<HealthRecord> records) {
    final workouts = records.where((r) => r.type == HealthDataType.WORKOUT).toList();
    final others   = records.where((r) => r.type != HealthDataType.WORKOUT).toList();

    final byType = <HealthDataType, List<HealthRecord>>{};
    for (final r in others) {
      byType.putIfAbsent(r.type, () => []).add(r);
    }

    final result = <HealthRecord>[];
    for (final typeRecords in byType.values) {
      final galaxy = typeRecords.where((r) => r.deviceName == 'Galaxy Watch').toList();
      final coros  = typeRecords.where((r) => r.deviceName == 'COROS').toList();
      final other  = typeRecords
          .where((r) => r.deviceName != 'Galaxy Watch' && r.deviceName != 'COROS')
          .toList();

      result.addAll(galaxy);
      result.addAll(other);

      // COROS 레코드 중 Galaxy와 겹치지 않는 것만 추가
      for (final c in coros) {
        final overlaps = galaxy.any(
          (g) => g.dateFrom.isBefore(c.dateTo) && g.dateTo.isAfter(c.dateFrom),
        );
        if (!overlaps) result.add(c);
      }
    }

    return [...result, ...workouts];
  }

  /// HealthRecord 리스트 → TodaySummary 집계
  TodaySummary aggregateToday(List<HealthRecord> records) {
    final d = deduplicateByPriority(records);

    final steps = d
        .where((r) => r.type == HealthDataType.STEPS)
        .fold(0, (s, r) => s + r.value.toInt());

    final calories = d
        .where((r) => r.type == HealthDataType.ACTIVE_ENERGY_BURNED)
        .fold(0.0, (s, r) => s + r.value);

    final hrList = d.where((r) => r.type == HealthDataType.HEART_RATE).toList();
    final avgHr = hrList.isEmpty
        ? 0.0
        : hrList.fold(0.0, (s, r) => s + r.value) / hrList.length;

    final spo2List = d
        .where((r) => r.type == HealthDataType.BLOOD_OXYGEN)
        .toList()
      ..sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
    final spo2 = spo2List.isEmpty ? 0.0 : spo2List.first.value;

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

    // DISTANCE_DELTA는 미터 단위 → 킬로미터로 변환
    final distanceKm = d
            .where((r) => r.type == HealthDataType.DISTANCE_DELTA)
            .fold(0.0, (s, r) => s + r.value) /
        1000;

    // WORKOUT 레코드별 동일 시간대 내 거리·칼로리·심박 매핑
    final workoutRecords = d.where((r) => r.type == HealthDataType.WORKOUT).toList();
    final workouts = workoutRecords.map((w) {
      double sumDist = 0;
      double sumCal  = 0;
      final hrInWindow = <double>[];

      for (final r in d) {
        final inWindow = !r.dateFrom.isBefore(w.dateFrom) && !r.dateTo.isAfter(w.dateTo);
        if (!inWindow) continue;
        if (r.type == HealthDataType.DISTANCE_DELTA) sumDist += r.value;
        if (r.type == HealthDataType.ACTIVE_ENERGY_BURNED) sumCal += r.value;
        if (r.type == HealthDataType.HEART_RATE) hrInWindow.add(r.value);
      }

      return WorkoutSession(
        exerciseType: w.value.toInt(),
        startTime:    w.dateFrom,
        endTime:      w.dateTo,
        distanceKm:   sumDist / 1000,
        calories:     sumCal,
        avgHeartRate: hrInWindow.isEmpty
            ? 0.0
            : hrInWindow.fold(0.0, (s, v) => s + v) / hrInWindow.length,
        deviceName: w.deviceName,
      );
    }).toList();

    return TodaySummary(
      steps:        steps,
      distanceKm:   distanceKm,
      calories:     calories,
      avgHeartRate: avgHr,
      spo2:         spo2,
      sleep:        sleep,
      workouts:     workouts,
    );
  }

  /// 이번 주(월~일) 요일별 운동 세션 맵 반환 (weekday 1=월 ~ 7=일)
  Future<Map<int, List<WorkoutSession>>> fetchWeekWorkouts() async {
    try {
      final now    = DateTime.now();
      final monday = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));

      final points = await _health.getHealthDataFromTypes(
        startTime: monday,
        endTime:   now,
        types:     _types,
      );
      final records = points.map(_toHealthRecord).toList();

      final result = <int, List<WorkoutSession>>{};
      for (int d = 1; d <= 7; d++) {
        final dayStart = monday.add(Duration(days: d - 1));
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

    // 수면 종료 이벤트
    for (final r in sorted.where((r) => r.type == HealthDataType.SLEEP_ASLEEP)) {
      events.add(TimelineEvent(
        time:   r.dateTo,
        type:   TimelineEventType.sleep,
        label:  '수면 종료',
        device: r.deviceName,
        data:   {'durationMin': r.dateTo.difference(r.dateFrom).inMinutes},
      ));
    }

    // 운동 이벤트
    for (final r in sorted.where((r) => r.type == HealthDataType.WORKOUT)) {
      events.add(TimelineEvent(
        time:   r.dateFrom,
        type:   TimelineEventType.workout,
        label:  buildExerciseName(r.dateFrom, r.value.toInt()),
        device: r.deviceName,
        data:   {'exerciseType': r.value.toInt(), 'endTime': r.dateTo},
      ));
    }

    // 심박 이벤트 — 시간당 마지막 1건만 (표시 밀도 조절)
    final hrByHour = <int, HealthRecord>{};
    for (final r in sorted.where((r) => r.type == HealthDataType.HEART_RATE)) {
      hrByHour[r.dateFrom.hour] = r;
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

    // 워치 교체 이벤트 — 인접 레코드 기기가 달라지는 순간 삽입
    String prevDevice = '';
    for (final r in sorted) {
      final dev = r.deviceName;
      if (prevDevice.isNotEmpty &&
          prevDevice != dev &&
          (dev == 'Galaxy Watch' || dev == 'COROS')) {
        events.add(TimelineEvent(
          time:   r.dateFrom,
          type:   TimelineEventType.watchSwap,
          label:  '워치 교체',
          device: dev,
          data:   {'from': prevDevice, 'to': dev},
        ));
      }
      if (dev == 'Galaxy Watch' || dev == 'COROS') prevDevice = dev;
    }

    events.sort((a, b) => a.time.compareTo(b.time));
    return events;
  }
```

- [ ] **Step 6: 테스트 실행 (통과 확인)**

```bash
flutter test test/health_logic_test.dart
```

Expected: 모든 테스트 PASS

- [ ] **Step 7: 커밋**

```bash
git add lib/services/health_service.dart test/health_logic_test.dart
git commit -m "feat: HealthService dedup·집계·주간·타임라인 메서드 추가"
```

---

### Task 4: 공통 위젯 — DeviceLegend, MetricCard

**Files:**
- Create: `lib/widgets/device_legend.dart`
- Create: `lib/widgets/metric_card.dart`

- [ ] **Step 1: lib/widgets/ 디렉터리 생성 확인 후 device_legend.dart 작성**

`lib/widgets/device_legend.dart`:
```dart
import 'package:flutter/material.dart';

// 출처 범례 — 파란점(Galaxy Watch) + 초록점(COROS) 가로 배치
class DeviceLegend extends StatelessWidget {
  const DeviceLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(const Color(0xFF378ADD)),
        const SizedBox(width: 4),
        const Text('Galaxy Watch', style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(width: 16),
        _dot(const Color(0xFF1D9E75)),
        const SizedBox(width: 4),
        const Text('COROS', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
```

- [ ] **Step 2: metric_card.dart 작성**

`lib/widgets/metric_card.dart`:
```dart
import 'package:flutter/material.dart';

// 단일 지표 카드 — 아이콘 + 수치 + 단위 + 기기 색 점
class MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color deviceColor;

  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.deviceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: deviceColor),
                const Spacer(),
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(color: deviceColor, shape: BoxShape.circle),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(unit, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 커밋**

```bash
git add lib/widgets/device_legend.dart lib/widgets/metric_card.dart
git commit -m "feat: DeviceLegend, MetricCard 공통 위젯"
```

---

### Task 5: CalorieRingChart + SleepCard 위젯

**Files:**
- Create: `lib/widgets/calorie_ring_chart.dart`
- Create: `lib/widgets/sleep_card.dart`

- [ ] **Step 1: calorie_ring_chart.dart 작성**

`lib/widgets/calorie_ring_chart.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

// 칼로리 도넛 링 차트 — Galaxy(파란) + COROS(초록) + 잔여량(회색)
class CalorieRingChart extends StatelessWidget {
  final double galaxyCalories;
  final double corosCalories;
  final double goalCalories;

  const CalorieRingChart({
    super.key,
    required this.galaxyCalories,
    required this.corosCalories,
    this.goalCalories = 500,
  });

  @override
  Widget build(BuildContext context) {
    final total     = galaxyCalories + corosCalories;
    final remaining = (goalCalories - total).clamp(0.0, goalCalories);

    final sections = <PieChartSectionData>[
      if (galaxyCalories > 0)
        PieChartSectionData(
          value: galaxyCalories,
          color: const Color(0xFF378ADD),
          radius: 22,
          showTitle: false,
        ),
      if (corosCalories > 0)
        PieChartSectionData(
          value: corosCalories,
          color: const Color(0xFF1D9E75),
          radius: 22,
          showTitle: false,
        ),
      PieChartSectionData(
        value: remaining > 0 ? remaining : (total == 0 ? goalCalories : 0),
        color: Colors.grey.shade200,
        radius: 22,
        showTitle: false,
      ),
    ];

    return SizedBox(
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: 270, // 12시 방향 시작
              sectionsSpace: 2,
              centerSpaceRadius: 55,
              sections: sections,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${total.toInt()}',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('kcal',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: sleep_card.dart 작성**

`lib/widgets/sleep_card.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 수면 카드 — 총 수면, 깊은잠, REM (Galaxy Watch 전용)
class SleepCard extends StatelessWidget {
  final SleepSummary? sleep;
  const SleepCard({super.key, required this.sleep});

  @override
  Widget build(BuildContext context) {
    if (sleep == null) {
      return Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.bedtime_outlined, color: Color(0xFF378ADD)),
              SizedBox(width: 8),
              Text('수면 데이터 없음', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    String fmt(Duration d) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return m > 0 ? '${h}h ${m}m' : '${h}h';
    }

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bedtime, color: Color(0xFF378ADD), size: 18),
                const SizedBox(width: 6),
                const Text('수면',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const Spacer(),
                Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(
                      color: Color(0xFF378ADD), shape: BoxShape.circle),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('총 수면', fmt(sleep!.total), Colors.indigo),
                _stat('깊은잠', fmt(sleep!.deep), Colors.blue),
                _stat('REM', fmt(sleep!.rem), Colors.teal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      );
}
```

- [ ] **Step 3: 커밋**

```bash
git add lib/widgets/calorie_ring_chart.dart lib/widgets/sleep_card.dart
git commit -m "feat: CalorieRingChart(fl_chart), SleepCard 위젯"
```

---

### Task 6: HomeScreen 완성

**Files:**
- Modify: `lib/screens/home_screen.dart`

- [ ] **Step 1: home_screen.dart 전체 교체**

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/health_service.dart';
import '../models/aggregated_data.dart';
import '../models/health_data.dart';
import '../widgets/device_legend.dart';
import '../widgets/metric_card.dart';
import '../widgets/calorie_ring_chart.dart';
import '../widgets/sleep_card.dart';

class HomeScreen extends StatefulWidget {
  final HealthService service;
  const HomeScreen({super.key, required this.service});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  TodaySummary _summary = const TodaySummary();
  List<HealthRecord> _records = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final records = await widget.service.fetchTodayData();
    final summary = widget.service.aggregateToday(records);
    if (!mounted) return;
    setState(() {
      _records  = records;
      _summary  = summary;
      _loading  = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('yyyy년 M월 d일 EEEE', 'ko').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Health Unify',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            Text(dateStr,
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const DeviceLegend(),
                  const SizedBox(height: 16),

                  Center(
                    child: CalorieRingChart(
                      galaxyCalories: _galaxyCalories(),
                      corosCalories: _corosCalories(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.4,
                    children: [
                      MetricCard(
                        icon: Icons.directions_walk,
                        label: '걸음수',
                        value: _summary.steps.toString(),
                        unit: 'steps',
                        deviceColor: const Color(0xFF378ADD),
                      ),
                      MetricCard(
                        icon: Icons.route,
                        label: '운동거리',
                        value: _summary.distanceKm.toStringAsFixed(1),
                        unit: 'km',
                        deviceColor: const Color(0xFF1D9E75),
                      ),
                      MetricCard(
                        icon: Icons.favorite,
                        label: '평균심박',
                        value: _summary.avgHeartRate > 0
                            ? _summary.avgHeartRate.toStringAsFixed(0)
                            : '—',
                        unit: 'bpm',
                        deviceColor: const Color(0xFF378ADD),
                      ),
                      MetricCard(
                        icon: Icons.speed,
                        label: '페이스',
                        value: _summary.avgPace,
                        unit: '/km',
                        deviceColor: const Color(0xFF1D9E75),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  SleepCard(sleep: _summary.sleep),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          icon: Icons.bloodtype,
                          label: 'SpO2',
                          value: _summary.spo2 > 0
                              ? '${_summary.spo2.toStringAsFixed(0)}%'
                              : '—',
                          unit: '혈중산소',
                          deviceColor: const Color(0xFF378ADD),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: const MetricCard(
                          icon: Icons.air,
                          label: 'VO2Max',
                          value: '—',
                          unit: 'ml/kg/min',
                          deviceColor: Color(0xFF1D9E75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  double _galaxyCalories() {
    final deduped = widget.service.deduplicateByPriority(_records);
    return deduped
        .where((r) =>
            r.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
            r.deviceName == 'Galaxy Watch')
        .fold(0.0, (s, r) => s + r.value);
  }

  double _corosCalories() {
    final deduped = widget.service.deduplicateByPriority(_records);
    return deduped
        .where((r) =>
            r.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
            r.deviceName == 'COROS')
        .fold(0.0, (s, r) => s + r.value);
  }
}
```

- [ ] **Step 2: 앱 실행 확인**

```bash
flutter run
```

Expected: 홈 탭에 날짜, 범례, 칼로리 링 차트, 4개 지표 카드(걸음수/운동거리/평균심박/페이스), 수면 카드, SpO2/VO2Max 표시

- [ ] **Step 3: 커밋**

```bash
git add lib/screens/home_screen.dart
git commit -m "feat: HomeScreen 완성 (칼로리 링·지표 그리드·수면 카드)"
```

---

### Task 7: WeeklyBarChart + WorkoutCard 위젯

**Files:**
- Create: `lib/widgets/weekly_bar_chart.dart`
- Create: `lib/widgets/workout_card.dart`

- [ ] **Step 1: weekly_bar_chart.dart 작성**

`lib/widgets/weekly_bar_chart.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/aggregated_data.dart';

// 이번 주 운동 시간 누적 막대 그래프 — Galaxy(파란)/COROS(초록) 색 구분
class WeeklyBarChart extends StatelessWidget {
  // key: weekday 1=월 ~ 7=일
  final Map<int, List<WorkoutSession>> weekData;
  const WeeklyBarChart({super.key, required this.weekData});

  @override
  Widget build(BuildContext context) {
    const labels = ['월', '화', '수', '목', '금', '토', '일'];
    final today = DateTime.now().weekday; // 1=월 ~ 7=일

    final groups = List.generate(7, (i) {
      final sessions = weekData[i + 1] ?? [];
      final gMin = sessions
          .where((w) => w.deviceName == 'Galaxy Watch')
          .fold(0.0, (s, w) => s + w.duration.inMinutes);
      final cMin = sessions
          .where((w) => w.deviceName == 'COROS')
          .fold(0.0, (s, w) => s + w.duration.inMinutes);

      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: gMin + cMin,
            rodStackItems: [
              BarChartRodStackItem(0,    gMin,        const Color(0xFF378ADD)),
              BarChartRodStackItem(gMin, gMin + cMin, const Color(0xFF1D9E75)),
            ],
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    return SizedBox(
      height: 110,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final isToday = v.toInt() + 1 == today;
                  return Text(
                    labels[v.toInt()],
                    style: TextStyle(
                      fontSize: 11,
                      color: isToday ? const Color(0xFF378ADD) : Colors.grey,
                      fontWeight:
                          isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                },
              ),
            ),
            leftTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: workout_card.dart 작성**

`lib/widgets/workout_card.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 운동 카드 — 종목 아이콘, 이름, 기기 출처, 상세 지표
class WorkoutCard extends StatelessWidget {
  final WorkoutSession workout;
  const WorkoutCard({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final isGalaxy    = workout.deviceName == 'Galaxy Watch';
    final deviceColor = isGalaxy ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);

    final dur = workout.duration;
    final durStr = dur.inHours > 0
        ? '${dur.inHours}h ${dur.inMinutes % 60}분'
        : '${dur.inMinutes}분';

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: deviceColor.withValues(alpha: 0.12),
                  child: Icon(_icon(workout.exerciseType),
                      color: deviceColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(workout.name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                      Text(
                        '${workout.startTime.hour.toString().padLeft(2, '0')}:'
                        '${workout.startTime.minute.toString().padLeft(2, '0')}'
                        ' · $durStr',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 8, height: 8,
                  decoration:
                      BoxDecoration(color: deviceColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(workout.deviceName,
                    style: TextStyle(fontSize: 11, color: deviceColor)),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('거리',
                    workout.distanceKm > 0
                        ? '${workout.distanceKm.toStringAsFixed(1)}km'
                        : '—'),
                _stat('페이스', workout.paceString),
                _stat('심박',
                    workout.avgHeartRate > 0
                        ? workout.avgHeartRate.toStringAsFixed(0)
                        : '—'),
                _stat('칼로리',
                    workout.calories > 0
                        ? workout.calories.toStringAsFixed(0)
                        : '—'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      );

  IconData _icon(int type) {
    switch (type) {
      case 56:  return Icons.directions_run;
      case 79:  return Icons.directions_walk;
      case 8:   return Icons.directions_bike;
      case 74:  return Icons.pool;
      case 80:  return Icons.fitness_center;
      case 37:  return Icons.hiking;
      default:  return Icons.sports;
    }
  }
}
```

- [ ] **Step 3: 커밋**

```bash
git add lib/widgets/weekly_bar_chart.dart lib/widgets/workout_card.dart
git commit -m "feat: WeeklyBarChart(fl_chart), WorkoutCard 위젯"
```

---

### Task 8: WorkoutScreen 완성

**Files:**
- Modify: `lib/screens/workout_screen.dart`

- [ ] **Step 1: workout_screen.dart 전체 교체**

```dart
import 'package:flutter/material.dart';
import '../services/health_service.dart';
import '../models/aggregated_data.dart';
import '../widgets/weekly_bar_chart.dart';
import '../widgets/workout_card.dart';

class WorkoutScreen extends StatefulWidget {
  final HealthService service;
  const WorkoutScreen({super.key, required this.service});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  List<WorkoutSession> _todayWorkouts = [];
  Map<int, List<WorkoutSession>> _weekWorkouts = {};
  late TabController _tabController;
  int _filterIndex = 0; // 0=전체, 1=Galaxy, 2=COROS

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) {
          setState(() => _filterIndex = _tabController.index);
        }
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final records = await widget.service.fetchTodayData();
    final summary = widget.service.aggregateToday(records);
    final week    = await widget.service.fetchWeekWorkouts();
    if (!mounted) return;
    setState(() {
      _todayWorkouts = summary.workouts;
      _weekWorkouts  = week;
      _loading       = false;
    });
  }

  List<WorkoutSession> get _filtered {
    switch (_filterIndex) {
      case 1:  return _todayWorkouts.where((w) => w.deviceName == 'Galaxy Watch').toList();
      case 2:  return _todayWorkouts.where((w) => w.deviceName == 'COROS').toList();
      default: return _todayWorkouts;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: const Text('운동 기록',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: '전체'), Tab(text: 'Galaxy'), Tab(text: 'COROS')],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('이번 주 운동 시간',
                              style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 12),
                          WeeklyBarChart(weekData: _weekWorkouts),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _dot(const Color(0xFF378ADD), 'Galaxy Watch'),
                              const SizedBox(width: 16),
                              _dot(const Color(0xFF1D9E75), 'COROS'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('오늘 운동 (${_filtered.length}건)',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 8),
                  if (_filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('운동 기록이 없습니다.',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...(_filtered.map((w) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: WorkoutCard(workout: w),
                        ))),
                ],
              ),
            ),
    );
  }

  Widget _dot(Color color, String label) => Row(
        children: [
          Container(
              width: 8, height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      );
}
```

- [ ] **Step 2: 앱 실행 확인**

```bash
flutter run
```

Expected: 운동 탭에 탭 필터(전체/Galaxy/COROS), 주간 막대 그래프, 오늘 운동 카드 목록 표시

- [ ] **Step 3: 커밋**

```bash
git add lib/screens/workout_screen.dart
git commit -m "feat: WorkoutScreen 완성 (탭 필터·주간 그래프·운동 카드)"
```

---

### Task 9: DonutTimelineChart + TimelineEventTile 위젯

**Files:**
- Create: `lib/widgets/donut_timeline_chart.dart`
- Create: `lib/widgets/timeline_event_tile.dart`

- [ ] **Step 1: donut_timeline_chart.dart 작성 (CustomPaint 2중 링)**

`lib/widgets/donut_timeline_chart.dart`:
```dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:health/health.dart';
import '../models/health_data.dart';

// 24시간 도넛 차트 (2중 링)
// 내부 링: 기기 활성 시간 — 파란(Galaxy), 초록(COROS), 회색(미착용)
// 외부 링: 운동 기록 구간 — 주황(#FF6D00) 하이라이트
// 자정(00:00)이 12시 방향, 시계 방향으로 시간 증가
class DonutTimelineChart extends StatefulWidget {
  final List<HealthRecord> records;
  const DonutTimelineChart({super.key, required this.records});

  @override
  State<DonutTimelineChart> createState() => _DonutTimelineChartState();
}

class _DonutTimelineChartState extends State<DonutTimelineChart> {
  int? _selectedHour;

  bool _deviceInHour(int h, String device) {
    return widget.records.any((r) {
      if (r.deviceName != device) return false;
      if (r.dateFrom.isEmpty) return false;
      final base      = DateTime(r.dateFrom.year, r.dateFrom.month, r.dateFrom.day);
      final hourStart = base.add(Duration(hours: h));
      final hourEnd   = hourStart.add(const Duration(hours: 1));
      return r.dateFrom.isBefore(hourEnd) && r.dateTo.isAfter(hourStart);
    });
  }

  String _hourSummary(int h) {
    if (_deviceInHour(h, 'Galaxy Watch')) return 'Galaxy Watch';
    if (_deviceInHour(h, 'COROS')) return 'COROS';
    return '미착용';
  }

  void _handleTap(Offset pos) {
    const size = 200.0;
    final center = const Offset(size / 2, size / 2);
    final dx   = pos.dx - center.dx;
    final dy   = pos.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);

    if (dist < 42 || dist > size / 2 - 4) {
      setState(() => _selectedHour = null);
      return;
    }
    // atan2 결과(3시=0°) → 12시 기준으로 변환
    double angle = atan2(dy, dx) * 180 / pi + 90;
    if (angle < 0) angle += 360;
    setState(() => _selectedHour = (angle / 15).floor() % 24);
  }

  @override
  Widget build(BuildContext context) {
    int galaxyH = 0, corosH = 0;
    for (int h = 0; h < 24; h++) {
      if (_deviceInHour(h, 'Galaxy Watch')) galaxyH++;
      else if (_deviceInHour(h, 'COROS')) corosH++;
    }

    return Column(
      children: [
        GestureDetector(
          onTapDown: (d) => _handleTap(d.localPosition),
          child: SizedBox(
            width: 200,
            height: 200,
            child: CustomPaint(
              painter: _DonutPainter(
                records: widget.records,
                selectedHour: _selectedHour,
                deviceInHour: _deviceInHour,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedHour != null
                          ? '${_selectedHour!.toString().padLeft(2, '0')}:00'
                          : '오늘',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _selectedHour != null
                          ? _hourSummary(_selectedHour!)
                          : '24h',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _summary(const Color(0xFF378ADD), 'Galaxy Watch', galaxyH),
            const SizedBox(width: 24),
            _summary(const Color(0xFF1D9E75), 'COROS', corosH),
          ],
        ),
      ],
    );
  }

  Widget _summary(Color color, String label, int hours) {
    final pct = (hours / 24 * 100).toStringAsFixed(0);
    return Column(
      children: [
        Text('${hours}h ($pct%)',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        Text('● $label',
            style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<HealthRecord> records;
  final int? selectedHour;
  final bool Function(int h, String device) deviceInHour;

  _DonutPainter({
    required this.records,
    required this.selectedHour,
    required this.deviceInHour,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center  = Offset(size.width / 2, size.height / 2);
    final outerR  = size.width / 2 - 6;   // 외부 운동 링 반경
    final midR    = outerR - 18;           // 기기 링 중심 반경
    const innerSW = 24.0;                  // 기기 링 stroke 두께
    const outerSW = 7.0;                   // 운동 링 stroke 두께

    for (int h = 0; h < 24; h++) {
      // 자정(00:00) = 12시(-π/2) 기준, 시계 방향 h*15°
      final startAngle = (-pi / 2) + h * 15 * pi / 180;
      final sweepAngle = 13.5 * pi / 180; // 15° 중 1.5° 간격

      final hasGalaxy = deviceInHour(h, 'Galaxy Watch');
      final hasCoros  = deviceInHour(h, 'COROS');
      final hasWorkout = records.any((r) {
        if (r.type != HealthDataType.WORKOUT) return false;
        if (r.dateFrom.isEmpty) return false;
        final base      = DateTime(r.dateFrom.year, r.dateFrom.month, r.dateFrom.day);
        final hStart    = base.add(Duration(hours: h));
        final hEnd      = hStart.add(const Duration(hours: 1));
        return r.dateFrom.isBefore(hEnd) && r.dateTo.isAfter(hStart);
      });

      Color innerColor;
      if (hasGalaxy) {
        innerColor = const Color(0xFF378ADD);
      } else if (hasCoros) {
        innerColor = const Color(0xFF1D9E75);
      } else {
        innerColor = Colors.grey.shade200;
      }
      if (selectedHour == h) {
        innerColor = innerColor.withValues(alpha: 0.55);
      }

      // 기기 링 그리기
      final innerPaint = Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerSW;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midR),
        startAngle,
        sweepAngle,
        false,
        innerPaint,
      );

      // 운동 외부 링 그리기
      if (hasWorkout) {
        final workoutPaint = Paint()
          ..color = const Color(0xFFFF6D00)
          ..style = PaintingStyle.stroke
          ..strokeWidth = outerSW
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: outerR - outerSW / 2),
          startAngle,
          sweepAngle,
          false,
          workoutPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.selectedHour != selectedHour || old.records.length != records.length;
}

// HealthRecord.dateFrom이 비어있는지 확인하는 확장
extension _DateCheck on DateTime {
  bool get isEmpty => year == 1970;
}
```

- [ ] **Step 2: timeline_event_tile.dart 작성**

`lib/widgets/timeline_event_tile.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 타임라인 단일 이벤트 항목 — 시각 + 세로선 + 아이콘 + 라벨
class TimelineEventTile extends StatelessWidget {
  final TimelineEvent event;
  final bool isLast;
  const TimelineEventTile({super.key, required this.event, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    final isGalaxy    = event.device == 'Galaxy Watch';
    final deviceColor = isGalaxy ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);
    final timeStr     =
        '${event.time.hour.toString().padLeft(2, '0')}:'
        '${event.time.minute.toString().padLeft(2, '0')}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 시각 + 연결선
        SizedBox(
          width: 48,
          child: Column(
            children: [
              Text(timeStr,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              if (!isLast)
                Container(
                    width: 2,
                    height: 44,
                    color: Colors.grey.shade200,
                    margin: const EdgeInsets.only(top: 4)),
            ],
          ),
        ),
        // 이벤트 내용
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _bgColor(),
                  child: Icon(_icon(), size: 16, color: _iconColor(deviceColor)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: event.type == TimelineEventType.watchSwap
                                  ? Colors.orange
                                  : null)),
                      Text(_subLabel(deviceColor),
                          style: TextStyle(fontSize: 11, color: deviceColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _bgColor() {
    switch (event.type) {
      case TimelineEventType.sleep:     return const Color(0xFFE8F0FF);
      case TimelineEventType.watchSwap: return const Color(0xFFFFF3E0);
      case TimelineEventType.workout:   return const Color(0xFFE8F4E8);
      case TimelineEventType.heartRate: return const Color(0xFFFCE4EC);
      case TimelineEventType.spo2:      return const Color(0xFFE3F2FD);
    }
  }

  Color _iconColor(Color deviceColor) {
    if (event.type == TimelineEventType.watchSwap) return Colors.orange;
    return deviceColor;
  }

  IconData _icon() {
    switch (event.type) {
      case TimelineEventType.sleep:     return Icons.bedtime;
      case TimelineEventType.watchSwap: return Icons.watch;
      case TimelineEventType.workout:   return Icons.fitness_center;
      case TimelineEventType.heartRate: return Icons.favorite;
      case TimelineEventType.spo2:      return Icons.bloodtype;
    }
  }

  String _subLabel(Color deviceColor) {
    switch (event.type) {
      case TimelineEventType.sleep:
        final min = event.data['durationMin'] as int? ?? 0;
        return '● ${event.device} · ${min ~/ 60}h ${min % 60}m';
      case TimelineEventType.watchSwap:
        return '${event.data['from']} → ${event.data['to']}';
      case TimelineEventType.workout:
        return '● ${event.device}';
      case TimelineEventType.heartRate:
        return '● ${event.device} · ${event.data['bpm']} bpm';
      case TimelineEventType.spo2:
        return '● ${event.device}';
    }
  }
}
```

- [ ] **Step 3: 커밋**

```bash
git add lib/widgets/donut_timeline_chart.dart lib/widgets/timeline_event_tile.dart
git commit -m "feat: DonutTimelineChart(CustomPaint 2중 링), TimelineEventTile"
```

---

### Task 10: TimelineScreen 완성

**Files:**
- Modify: `lib/screens/timeline_screen.dart`

- [ ] **Step 1: timeline_screen.dart 전체 교체**

```dart
import 'package:flutter/material.dart';
import '../services/health_service.dart';
import '../models/health_data.dart';
import '../models/aggregated_data.dart';
import '../widgets/donut_timeline_chart.dart';
import '../widgets/timeline_event_tile.dart';

class TimelineScreen extends StatefulWidget {
  final HealthService service;
  const TimelineScreen({super.key, required this.service});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  bool _loading = true;
  List<HealthRecord> _records = [];
  List<TimelineEvent> _events = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final records = await widget.service.fetchTodayData();
    final events  = widget.service.buildTimeline(records);
    if (!mounted) return;
    setState(() {
      _records = records;
      _events  = events;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: const Text('하루 타임라인',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 타임라인 이벤트 목록
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('시간순 활동',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 12),
                          if (_events.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('활동 기록이 없습니다.',
                                    style: TextStyle(color: Colors.grey)),
                              ),
                            )
                          else
                            ...(_events.asMap().entries.map((e) =>
                                TimelineEventTile(
                                  event: e.value,
                                  isLast: e.key == _events.length - 1,
                                ))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 24시간 도넛 차트
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('24시간 활동 분포',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 16),
                          DonutTimelineChart(records: _records),
                          const SizedBox(height: 8),
                          const Text('세그먼트 탭 → 시간대 상세',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
```

- [ ] **Step 2: 앱 실행 확인**

```bash
flutter run
```

Expected: 타임라인 탭에 이벤트 목록(수면/운동/심박/워치교체)과 24h 도넛 차트(기기별 색상, 운동 시간 주황 외부 링) 표시. 차트 세그먼트 탭 시 중앙 텍스트 변경

- [ ] **Step 3: 커밋**

```bash
git add lib/screens/timeline_screen.dart
git commit -m "feat: TimelineScreen 완성 (이벤트 목록 + 24h 도넛 차트)"
```

---

### Task 11: SettingsScreen + 테스트 정리

**Files:**
- Modify: `lib/screens/settings_screen.dart`
- Modify: `test/widget_test.dart`

- [ ] **Step 1: settings_screen.dart 최종 확인 (이미 완성)**

Task 1에서 생성한 `lib/screens/settings_screen.dart` 내용이 아래와 같으면 그대로 사용:
```dart
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('설정',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF378ADD),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.settings, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('설정 (Phase 4에서 구현 예정)',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: widget_test.dart 교체 (MyApp 참조 제거)**

`test/widget_test.dart` 전체 교체:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_uniapp/main.dart';

void main() {
  testWidgets('앱 시작 시 4탭 NavigationBar가 렌더링된다', (WidgetTester tester) async {
    await tester.pumpWidget(const HealthApp());
    await tester.pump(); // 첫 프레임 렌더링

    // 4개 탭 레이블 확인 (NavigationBar 내)
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('홈'), findsWidgets);
    expect(find.text('운동'), findsWidgets);
    expect(find.text('타임라인'), findsWidgets);
    expect(find.text('설정'), findsWidgets);
  });
}
```

- [ ] **Step 3: 전체 테스트 실행**

```bash
flutter test
```

Expected: `health_logic_test.dart` 모든 테스트 PASS. `widget_test.dart`도 PASS (Health Connect 실제 연결 불필요 — NavigationBar 렌더링만 확인)

- [ ] **Step 4: 최종 빌드 확인**

```bash
flutter run
```

Expected: 4탭 모두 정상 작동. 실기기(Galaxy S23) 연결 시 Health Connect 데이터가 각 화면에 표시됨

- [ ] **Step 5: 최종 커밋**

```bash
git add lib/screens/settings_screen.dart test/widget_test.dart
git commit -m "feat: Phase 3 완성 — 4탭 UI (홈·운동·타임라인·설정)"
```
