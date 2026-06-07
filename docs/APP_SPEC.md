# Health Unify — 앱 스펙 (UI 구성 + 데이터 흐름)

> **목적**: 다음 개발 세션에서 바로 이어서 작업할 수 있도록 현재 앱 상태를 정리.  
> **마지막 업데이트**: 2026-06-07

---

## 앱 개요

| 항목 | 내용 |
|------|------|
| 앱 이름 | Health Unify |
| 패키지 ID | `com.icarusmook.health_uniapp` |
| 플랫폼 | Android (Samsung Galaxy S23, Android 14+) |
| 프레임워크 | Flutter 3.44.1 (Dart) |
| 데이터 허브 | Android Health Connect (`health` 패키지 ^12.0.0) |
| 연동 기기 | Galaxy Watch 8 Classic (삼성헬스) + COROS PACE 3 |

### 기기 착용 패턴
| 시간대 | 기기 | 주요 데이터 |
|--------|------|------------|
| 00:00~14:00 | Galaxy Watch 8 Classic | 수면·심박·걸음수·SpO2 |
| 14:00~22:00 | COROS PACE 3 | 운동·페이스·거리 |
| 22:00~24:00 | Galaxy Watch 8 Classic | 심박·취침 전 활동 |

---

## 색상 체계

| 항목 | 색상 | 코드 |
|------|------|------|
| Galaxy Watch | 파랑 | `#378ADD` |
| COROS | 초록 | `#1D9E75` |
| 수면 (타임라인 도넛) | 인디고 | `#3F51B5` |
| 현재 시각 인디케이터 | 빨강 | `#E53935` |
| 운동 (calorie donut) | 기기 색 | Galaxy=파랑, COROS=초록 |

---

## 화면 구성 (4탭 NavigationBar)

---

### 탭 1 — 홈 (오늘 요약) `home_screen.dart`

```
AppBar: "Health Unify" + 날짜 + 새로고침 버튼
DeviceLegend: 파란점(Galaxy Watch) / 초록점(COROS)

SplitMetricCard — 걸음수
  합계: Galaxy 걸음수만 (COROS는 steps 미기록)
  Galaxy행: galaxySteps
  COROS행:  corosDistanceKm > 0 ? "운동 X.Xkm" : "—"

SplitMetricCard — 운동거리
  합계: distanceKm (Galaxy + COROS 합산)
  Galaxy행: galaxyDistanceKm
  COROS행:  corosDistanceKm

Row(2열):
  MetricCard — 평균심박 (avgHeartRate bpm, 파랑)
  MetricCard — 페이스 (avgPace /km, 초록, COROS 운동 기준)

SleepCard — 수면 (Galaxy Watch 전용)
  총 수면 / 깊은잠 / REM

Row(2열):
  MetricCard — SpO2 혈중산소 (Galaxy Watch, 파랑)
  MetricCard — VO2Max (항상 "—", health 패키지 미지원)
```

**데이터 연결**: `HealthService.fetchTodayData()` → `aggregateToday()` → `TodaySummary`

---

### 탭 2 — 운동 기록 `workout_screen.dart`

```
AppBar: "운동 기록" + 새로고침
TabBar: 전체 / Galaxy / COROS  (필터)

CalorieDonutChart (외부 제어형)
  - 24시간 회색 배경 링에 운동 세션 호 표시
  - 분 단위 정밀 각도 (12시=자정, 시계방향)
  - 4방향 레이블: 0시/6시/12시/18시
  - 기기 색으로 구분 (Galaxy=파랑, COROS=초록)
  - 탭: 해당 세션 하이라이트 + 중앙에 이름·칼로리·시간범위
  - 중앙 기본 상태: G Xkcal / C Xkcal / 합계 Xkcal
  - selectedIndex: 부모(_WorkoutScreenState)가 관리

WeeklyBarChart — 최근 7일 운동 시간
  key 0=6일전 ~ 6=오늘, Galaxy/COROS 색 구분 막대

오늘 운동 세션 목록 (GestureDetector + WorkoutCard)
  - 탭 시 도넛 차트 연동 (selectedIndex 갱신)
  - 세션 카드: 아이콘, 기기명, 시간, 거리·페이스·칼로리
```

**상태**:
- `_filterIndex` (0=전체, 1=Galaxy, 2=COROS)
- `_filtered` (필터 캐시)
- `_selectedWorkoutIndex` (도넛↔카드 연동)
- `_galaxyCalories`, `_corosCalories` (필터 기준 getter)

**데이터 연결**: `fetchTodayData()` + `aggregateToday()` + `fetchWeekWorkouts()`

---

### 탭 3 — 하루 타임라인 `timeline_screen.dart`

```
AppBar: "하루 타임라인" + 새로고침

[1] DonutTimelineChart — 24시간 활동 분포 도넛 (최상단)
  배경(회색)   = 일상생활
  인디고 호    = 수면 (SLEEP_ASLEEP, 정밀 시각)
  파랑 호      = Galaxy Watch 운동 (WORKOUT)
  초록 호      = COROS 운동 (WORKOUT)
  빨간 삼각형  = 현재 시각 인디케이터 (링 바깥)
  4방향 레이블: 0시/6시/12시/18시
  탭 인터랙션: 구간 탭 → 중앙에 이름·시간범위·지속시간
  범례(2행×2열): 수면 Xh / 일상생활 Xh / Galaxy운동 Xh / COROS운동 Xh
  일상생활 계산: 자정~현재 경과 시간 − 수면 − 운동 (24시간 기준 아님)

[2] _TimelineCard "운동 기록" (접기/펼치기 가능)
  TimelineEventType: sleep, workout, watchSwap 이벤트
  TimelineEventTile: 아이콘, 시간, 기기, 설명

[3] _TimelineCard "측정 데이터" (접기/펼치기 가능)
  TimelineEventType: heartRate, spo2 이벤트
  시간당 1건으로 밀도 조절
```

**데이터 연결**: `fetchTodayData()` → `buildTimeline()` → `List<TimelineEvent>`

---

### 탭 4 — 설정 `settings_screen.dart`

현재 플레이스홀더. `fetchDebugSourceApps()`로 Health Connect 소스 앱 목록 표시 기능 있음.

---

## 데이터 흐름

```
Health Connect
     │
     ▼
HealthService.fetchTodayData()
  └─ _health.getHealthDataFromTypes(midnight ~ now, _types)
  └─ _toHealthRecord()  ← WorkoutHealthValue 분기 처리
     │
     ▼
List<HealthRecord>  (raw, 중복 포함)
     │
     ├── aggregateToday(records)
     │     ├── deduplicateByPriority()    ← Galaxy 우선, WORKOUT 양쪽 유지
     │     │     └── _removeContainedRecords()  ← 삼성헬스 이중 집계 제거
     │     ├── 걸음수: Galaxy + COROS 별도 집계 (전일 구간 중복 방지)
     │     ├── 칼로리: TOTAL_CALORIES_BURNED 우선, 없으면 ACTIVE_ENERGY_BURNED
     │     └── WorkoutSession 생성: workoutCalories 우선, 없으면 시간창 합산
     │           └─► TodaySummary
     │
     ├── buildTimeline(records)
     │     └─► List<TimelineEvent>
     │
     └── fetchWeekWorkouts()
           └─► Map<int, List<WorkoutSession>>  (0=6일전~6=오늘)
```

---

## Health Connect 읽기 타입 목록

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
  HealthDataType.DISTANCE_DELTA,  // VO2MAX는 health 12.x 미지원으로 제외
];
```

---

## 운동 이름 자동 생성 규칙

```dart
// 시간대
getTimePeriod(hour): 새벽/아침/오전/점심/오후/저녁/밤/심야

// 운동 종목 (Health Connect ExerciseSessionRecord 코드)
{56: '러닝', 79: '산책', 8: '자전거', 74: '수영', 80: '근력 운동', 37: '하이킹'}

// 최종: "저녁 러닝", "점심 산책" 등
buildExerciseName(startTime, exerciseType)
```

---

## 중복 제거 정책

| 상황 | 처리 |
|------|------|
| Galaxy + COROS 같은 시간대 (WORKOUT 외) | Galaxy 유지, COROS 제거 |
| WORKOUT | 양쪽 모두 유지 (운동 탭에서 출처 구분 표시) |
| 삼성헬스 이중 집계 (포함 관계 구간) | 큰 구간 유지, 작은 구간 제거 |
| 걸음수 COROS별도 집계 | dedup 밖에서 별도 처리 (전일 구간 겹침 방지) |

---

## 알려진 이슈 및 미완료 항목

| # | 항목 | 상태 |
|---|------|------|
| 1 | COROS Health Connect 연동 | 기기 설정 필요 (코드 무관) |
| 2 | VO2Max 표시 | health 패키지 미지원 → 항상 "—" |
| 3 | calorie_ring_chart.dart | 미사용 파일 — 삭제 예정 |
| 4 | 설정 화면 | 플레이스홀더 상태 |
| 5 | COROS 걸음수 | PACE 3 미지원 — 홈에서 운동거리(km)로 대체 표시 중 |

---

## Phase 4 개발 예정

- [ ] 설정 화면 (목표 걸음수·칼로리 설정, 데이터 소스 확인)
- [ ] 홈 위젯 (Android App Widget)
- [ ] 알림 (운동 목표 달성 시)
- [ ] Claude API 연동 운동 분석
- [ ] calorie_ring_chart.dart 삭제
