# Health Unify — 개발 히스토리 & 트러블슈팅 가이드

> **목적**: Phase 1~3 개발 과정에서 구현한 항목, 겪은 문제와 해결책을 기록.
> 향후 오류 수정·기능 추가·유지보수 시 같은 실수를 반복하지 않기 위한 참고 자료.

---

## 프로젝트 개요

| 항목 | 내용 |
|------|------|
| 앱 이름 | Health Unify |
| 플랫폼 | Android (Samsung Galaxy S23) |
| 프레임워크 | Flutter (Dart) |
| 데이터 허브 | Android Health Connect |
| 연동 기기 | Galaxy Watch 8 Classic (삼성헬스) + COROS PACE 3 |
| 패키지 ID | `com.icarusmook.health_uniapp` |

### 기기 사용 패턴

| 시간대 | 기기 | 주요 데이터 |
|--------|------|------------|
| 00:00~14:00 | Galaxy Watch 8 Classic | 수면·심박·걸음수·SpO2 |
| 14:00~22:00 | COROS PACE 3 | 운동·페이스·거리·VO2Max |
| 22:00~24:00 | Galaxy Watch 8 Classic | 심박·취침 전 활동 |

---

## 핵심 패키지 버전

```yaml
health: ^12.0.0       # Health Connect Android 연동 (HealthDataType, Health())
fl_chart: ^0.69.0     # 바차트·도넛차트·링차트
intl: ^0.20.0         # 날짜 한국어 포맷 (DateFormat)
url_launcher: ^6.0.0  # Health Connect 앱 설치 페이지 이동
```

### Android 빌드 설정 (중요)

```kotlin
// android/app/build.gradle.kts
compileSdk = 36          // url_launcher_android, androidx.core 1.17.0 요구사항
minSdk = 26              // Health Connect 최소 요구사항 (Android 8.0)
```

---

## 파일 구조

```
lib/
├── main.dart                        # 앱 진입점, 4탭 NavigationBar
├── models/
│   ├── health_data.dart             # HealthRecord (raw 레코드)
│   │                                #   + workoutCalories (WorkoutHealthValue.totalEnergyBurned)
│   │                                #   + workoutDistanceM (WorkoutHealthValue.totalDistance)
│   └── aggregated_data.dart        # TodaySummary, WorkoutSession, SleepSummary,
│                                    #   TimelineEvent, 운동명 헬퍼
│                                    #   + WorkoutSession.isGalaxyWatch/isCoros/displayDeviceName
│                                    #   + TodaySummary.galaxySteps/corosSteps/galaxyDistanceKm/corosDistanceKm
├── services/
│   └── health_service.dart         # Health Connect 연동 전담 (싱글톤)
│                                    #   + isGalaxyDevice/isCorosDevice 정적 헬퍼
│                                    #   + fetchDebugSourceApps (설정 화면용)
│                                    #   + _workoutTypeToCode() (HealthWorkoutActivityType → int)
│                                    #   + WorkoutHealthValue 분기 처리 (_toHealthRecord)
├── screens/
│   ├── home_screen.dart            # 화면1: 오늘 요약 (걸음수·거리·심박·수면·SpO2)
│   │                                #   CalorieDonutChart 제거됨 (운동탭으로 이동)
│   ├── workout_screen.dart         # 화면2: 운동 기록 (도넛차트+세션 카드 연동)
│   │                                #   _selectedWorkoutIndex 상태, 카드 탭 시 도넛 하이라이트
│   ├── timeline_screen.dart        # 화면3: 하루 타임라인 (운동/측정 섹션 분리, 접기)
│   └── settings_screen.dart        # 화면4: 설정 (데이터 소스 확인 기능)
└── widgets/
    ├── device_legend.dart           # 기기 출처 범례 (파란점/초록점)
    ├── metric_card.dart             # 지표 카드 (걸음수·거리·심박·페이스)
    ├── split_metric_card.dart       # 기기별 분리 지표 카드 (합계 + Galaxy/COROS 분리)
    ├── calorie_donut_chart.dart     # 24시간 도넛 차트 (운동탭 전용, 외부 제어형)
    │                                #   selectedIndex + onSessionSelected 콜백으로 부모와 연동
    ├── calorie_ring_chart.dart      # (구) 칼로리 링 차트 — 현재 미사용
    ├── sleep_card.dart              # 수면 카드
    ├── weekly_bar_chart.dart        # 일별 운동 막대 차트 (key 0=6일전~6=오늘)
    ├── workout_card.dart            # 운동 세션 카드
    ├── donut_timeline_chart.dart    # 24시간 도넛 차트 (타임라인 화면용)
    └── timeline_event_tile.dart     # 타임라인 이벤트 타일

android/
├── app/src/main/
│   ├── AndroidManifest.xml         # Health Connect 권한 선언
│   └── kotlin/.../MainActivity.kt  # FlutterFragmentActivity (중요!)
```

---

## Phase 1 — Flutter 환경 설정

### 구현 항목
- Flutter SDK 설치 및 Android Studio 연동
- USB 디버깅으로 Galaxy S23 연결
- 기본 앱 프로젝트 생성 (`health_uniapp`)
- `health`, `url_launcher` 패키지 추가

### 트러블슈팅

#### T1-1. minSdk 버전 오류
- **증상**: `health` 패키지 추가 후 빌드 실패
- **원인**: 기본 minSdk(21)가 Health Connect 요구사항 미달
- **해결**: `android/app/build.gradle.kts`에서 `minSdk = 26` 설정
- **주의**: minSdk를 올리면 Android 8.0 미만 기기에서 앱 설치 불가 (사용 기기가 S23이므로 무관)

#### T1-2. compileSdk 버전 오류
- **증상**: `url_launcher_android` 또는 `androidx.core` 빌드 오류
- **해결**: `compileSdk = 36` 명시 (flutter.compileSdkVersion 기본값이 낮을 수 있음)

---

## Phase 2 — Health Connect 권한 및 데이터 읽기

### 구현 항목

**AndroidManifest.xml 권한 선언** (전체 목록):
```xml
<uses-permission android:name="android.permission.health.READ_STEPS"/>
<uses-permission android:name="android.permission.health.READ_HEART_RATE"/>
<uses-permission android:name="android.permission.health.READ_ACTIVE_CALORIES_BURNED"/>
<uses-permission android:name="android.permission.health.READ_TOTAL_CALORIES_BURNED"/>
<uses-permission android:name="android.permission.health.READ_SLEEP"/>
<uses-permission android:name="android.permission.health.READ_OXYGEN_SATURATION"/>
<uses-permission android:name="android.permission.health.READ_EXERCISE"/>
<uses-permission android:name="android.permission.health.READ_DISTANCE"/>   <!-- Phase 3에서 추가 -->
<uses-permission android:name="android.permission.health.READ_WEIGHT"/>
<uses-permission android:name="android.permission.health.READ_VO2_MAX"/>
```

**`queries` 블록** (Health Connect 앱 존재 여부 쿼리용):
```xml
<queries>
    <package android:name="com.google.android.apps.healthdata" />
    <intent>
        <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />
    </intent>
</queries>
```

**`activity-alias`** (권한 사용 현황 조회 허용):
```xml
<activity-alias
    android:name="ViewPermissionUsageActivity"
    android:exported="true"
    android:targetActivity=".MainActivity"
    android:permission="android.permission.START_VIEW_PERMISSION_USAGE">
    <intent-filter>
        <action android:name="android.intent.action.VIEW_PERMISSION_USAGE" />
        <category android:name="android.intent.category.HEALTH_PERMISSIONS" />
    </intent-filter>
</activity-alias>
```

**`HealthService` 핵심 메서드**:

| 메서드 | 역할 |
|--------|------|
| `getHealthConnectStatus()` | SDK 설치 여부 확인 (sdkAvailable/Unavailable/NotSupported) |
| `checkPermissions()` | 현재 권한 허용 여부만 확인 (다이얼로그 없음) |
| `requestPermissions()` | 권한 요청 다이얼로그 표시 |
| `fetchTodayData()` | 오늘 자정~현재 raw 레코드 읽기 |

### 트러블슈팅

#### T2-1. HealthDataType.VO2MAX 미지원
- **증상**: `health` 12.x에 `VO2MAX` 상수 없어 컴파일 오류
- **해결**: `_types` 목록에서 제거, UI에서는 '—' 표시 (CLAUDE.md 기록)
- **주의**: 패키지 업그레이드 시 재확인 필요

#### T2-2. NumericHealthValue 타입 캐스팅
- **증상**: `p.value as double` 런타임 에러
- **원인**: `health` 패키지 value는 `HealthValue` 추상 타입
- **해결**:
  ```dart
  final value = p.value is NumericHealthValue
      ? (p.value as NumericHealthValue).numericValue.toDouble()
      : 0.0;
  ```

#### T2-3. Health Connect 미설치 기기 대응
- `getHealthConnectSdkStatus()` null 반환 가능 (iOS 등)
- `?? HealthConnectSdkStatus.sdkUnavailable` null 병합 연산자 필수

---

## Phase 3 — 4탭 UI 화면 구현

### 구현 항목

#### 데이터 모델 (`aggregated_data.dart`)
- `TodaySummary`: 홈 화면 집계 (steps, distanceKm, calories, avgHeartRate, spo2, sleep, workouts)
- `WorkoutSession`: 운동 세션 (exerciseType, startTime, endTime, distanceKm, calories, avgHeartRate, deviceName)
- `SleepSummary`: 수면 요약 (total, deep, rem)
- `TimelineEvent` + `TimelineEventType` enum: 타임라인 이벤트

#### 운동명 헬퍼 (CLAUDE.md 규칙)
```dart
// 시간대 → 한국어 (새벽/아침/오전/점심/오후/저녁/밤/심야)
String getTimePeriod(int hour)

// exerciseType 코드 → 한국어 종목명
const Map<int, String> _exerciseNames = {
  56: '러닝', 79: '산책', 8: '자전거',
  74: '수영', 80: '근력 운동', 37: '하이킹',
};

// 최종 이름: "저녁 러닝", "점심 산책"
String buildExerciseName(DateTime start, int type)
```

#### `HealthService` 집계 메서드

| 메서드 | 역할 |
|--------|------|
| `deduplicateByPriority()` | 기기 간 중복 제거 (Galaxy 우선, COROS 시간 겹침 제거) |
| `_removeContainedRecords()` | 같은 기기 내 포함 관계 중복 제거 (삼성헬스 이중 집계 방지) |
| `aggregateToday()` | raw 레코드 → TodaySummary 집계 |
| `fetchWeekWorkouts()` | 이번 주 요일별 운동 세션 맵 반환 |
| `buildTimeline()` | raw 레코드 → 시간순 타임라인 이벤트 목록 |

#### 화면 및 위젯

| 파일 | 설명 |
|------|------|
| `home_screen.dart` | 칼로리 링차트(기기별 색 분리), SplitMetricCard(걸음수·거리 합계+기기별), 수면 카드, SpO2 |
| `workout_screen.dart` | 탭 필터(전체/Galaxy/COROS), 일별 막대그래프(최근 7일), 오늘 운동 목록 |
| `timeline_screen.dart` | 운동 섹션·측정 섹션 분리, 섹션 접기/펼치기, 24시간 도넛 차트 |
| `settings_screen.dart` | 데이터 소스 확인(타입별 sourceApp + Galaxy/COROS/미식별 뱃지) |
| `split_metric_card.dart` | 좌: 합계(큰 폰트), 우: Galaxy(파란)/COROS(초록) 각각 표시하는 분리형 지표 카드 |

### 트러블슈팅

#### T3-1. READ_DISTANCE 권한 누락 → SecurityException
- **증상**: `Unable to return DISTANCE_DELTA due to SecurityException: Caller requires one of the permissions for record type 7`
- **원인**: `DISTANCE_DELTA` 타입을 읽으려면 `READ_DISTANCE` 권한이 AndroidManifest에 있어야 함. 초기 구현 시 누락.
- **해결**: AndroidManifest.xml에 추가
  ```xml
  <uses-permission android:name="android.permission.health.READ_DISTANCE"/>
  ```
- **교훈**: `_types` 리스트에 새 HealthDataType을 추가할 때는 반드시 대응하는 manifest 권한도 함께 추가해야 함.

#### T3-2. `checkPermissions()` vs `requestPermissions()` 혼용
- **증상**: 권한 미부여 상태에서도 다이얼로그가 뜨지 않아 데이터 0건
- **원인**: `checkPermissions()`는 권한 조회만 하고 다이얼로그를 띄우지 않음. 각 화면 `_load()`에서 `checkPermissions()`를 잘못 사용함.
- **해결**: 각 화면 `_load()` 시작에서 `requestPermissions()` 사용
- **규칙**:
  ```
  checkPermissions()  → 권한 부여 여부만 bool 확인 (다이얼로그 X)
  requestPermissions() → 권한 요청 다이얼로그 표시 (미부여 시 팝업)
  ```

#### T3-3. FlutterActivity → FlutterFragmentActivity 미변경
- **증상**: `I/FLUTTER_HEALTH: Permission launcher not found` (3회 반복), 모든 데이터 SecurityException
- **원인**: `health` 패키지의 ActivityResultLauncher는 `FlutterFragmentActivity` 기반 Activity에서만 등록됨. 기본 `FlutterActivity`에서는 launcher 등록 불가.
- **해결**: `android/app/src/main/kotlin/.../MainActivity.kt` 수정
  ```kotlin
  // 변경 전 (잘못됨)
  import io.flutter.embedding.android.FlutterActivity
  class MainActivity : FlutterActivity()

  // 변경 후 (정상)
  import io.flutter.embedding.android.FlutterFragmentActivity
  class MainActivity : FlutterFragmentActivity()
  ```
- **교훈**: `health` 패키지를 사용하는 Flutter Android 앱은 **반드시** `FlutterFragmentActivity`를 사용해야 함. 새 프로젝트 생성 시 가장 먼저 적용할 것.

#### T3-4. IndexedStack 동시 초기화 → 권한 요청 3회 중복
- **증상**: 앱 시작 시 `requestPermissions()` 3회 동시 호출 → 다이얼로그 충돌
- **원인**: `IndexedStack`은 모든 화면을 동시에 build하므로 HomeScreen, WorkoutScreen, TimelineScreen이 각자 `initState` → `addPostFrameCallback` → `_load()` → `requestPermissions()` 를 동시에 호출
- **해결**: `HealthService`에 동시 요청 방지 플래그 추가
  ```dart
  bool _permissionRequestInProgress = false;

  Future<bool> requestPermissions() async {
    if (_permissionRequestInProgress) {
      return await _health.hasPermissions(_types) ?? false;
    }
    _permissionRequestInProgress = true;
    try {
      return await _health.requestAuthorization(_types);
    } finally {
      _permissionRequestInProgress = false;
    }
  }
  ```

#### T3-5. MetricCard RenderFlex overflow
- **증상**: 홈 화면 GridView에서 `A RenderFlex overflowed by 9.7 pixels`
- **원인**: `childAspectRatio: 1.4`가 MetricCard 내용을 담기에 너무 작음
- **해결**: `childAspectRatio: 1.2`로 변경
- **교훈**: GridView childAspectRatio는 실제 디바이스 해상도에서 꼭 확인 필요

#### T3-6. 운동 세션 내 심박/거리 집계 오류 (교차 구간 검사)
- **증상**: 운동 세션에 거리·심박이 0으로 집계됨
- **원인**: 서브 레코드가 운동 세션 창 안에 완전히 포함되어야만 집계하는 엄격한 조건 사용
- **해결**: 표준 구간 교차 조건으로 변경
  ```dart
  // 변경 전 (너무 엄격)
  final inWindow = r.dateFrom >= w.dateFrom && r.dateTo <= w.dateTo;

  // 변경 후 (표준 교차)
  final inWindow = r.dateFrom.isBefore(w.dateTo) && r.dateTo.isAfter(w.dateFrom);
  ```

#### T3-7. DonutTimelineChart 성능 — `shouldRepaint` 오류
- **증상**: 탭 할 때마다 전체 다시 그리기 또는 반대로 선택 시간대 반영 안 됨
- **원인 1**: `shouldRepaint`에서 List를 `==`로 비교하면 항상 false (동일 인스턴스여도 다름)
- **해결**: `identical()` 사용 (리스트 인스턴스 동일성 체크)
  ```dart
  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.selectedHour != selectedHour || !identical(old.hourSlots, hourSlots);
  ```
- **원인 2**: 24개 슬롯 계산을 `build()` 내에서 매 프레임 수행
- **해결**: `_HourSlot` 리스트를 `initState`·`didUpdateWidget`에서 사전계산
  ```dart
  late List<_HourSlot> _slots;

  @override
  void initState() {
    super.initState();
    _slots = _buildSlots(widget.records);
  }

  @override
  void didUpdateWidget(DonutTimelineChart old) {
    super.didUpdateWidget(old);
    if (!identical(old.records, widget.records)) {
      _slots = _buildSlots(widget.records);
    }
  }
  ```

#### T3-8. `hrByHour` 복합 키 누락
- **증상**: 여러 날 데이터를 한번에 처리할 때 시간대 심박 이벤트가 덮어씌워짐
- **원인**: `hrByHour` 맵 키를 `hour`만 사용 → 다른 날 같은 시간이 충돌
- **해결**: `'${r.dateFrom.day}:${r.dateFrom.hour}'` 복합 키 사용

#### T3-9. WorkoutScreen `_filtered` 캐시
- **증상**: 탭 전환 시마다 `build()` 내에서 `List.where()` 재실행 → 성능 저하
- **해결**: `_filtered` 를 State 필드로 선언하고 `_applyFilter()` 메서드로 명시적 갱신
  ```dart
  List<WorkoutSession> _filtered = [];

  void _applyFilter() {
    // 탭 전환 및 데이터 로드 완료 시에만 호출
  }
  ```

#### T3-10. 삼성헬스 이중 집계 (같은 기기 내 포함 관계 레코드)
- **증상**: 앱 집계값이 삼성헬스·COROS 앱 표시값과 크게 다름
- **원인**: 삼성헬스는 동일 데이터를 "5분 단위 + 30분 집계"처럼 이중 기록. 단순 합산 시 2배로 집계됨.
- **해결**: `_removeContainedRecords()` 추가 — 구간 길이 내림차순 정렬 후 큰 구간에 완전히 포함되는 레코드 제거
  ```dart
  // 포함 관계 판정: k가 r을 완전히 포함
  final isContained = kept.any((k) =>
      !k.dateFrom.isAfter(r.dateFrom) && !k.dateTo.isBefore(r.dateTo));
  ```
- **교훈**: Health Connect raw 레코드 합산 전에 반드시 같은 기기 내 포함 관계 중복 제거 필요.

#### T3-11. ADB 설치 실패 (서명 충돌)
- **증상**: `adb: failed to install app-debug.apk: Error launching application`
- **원인**: 다른 서명 키로 빌드된 APK가 이미 기기에 설치되어 있는 경우
- **해결**: 먼저 기존 앱 제거 후 재설치
  ```
  adb uninstall com.icarusmook.health_uniapp
  C:\flutter\flutter\bin\flutter.bat run
  ```

#### T3-12. widget_test 한국어 로케일 초기화 오류
- **증상**: `DateFormat('ko_KR')` 사용 시 테스트 실패
- **해결**: 테스트 파일에 `setUpAll` 추가
  ```dart
  setUpAll(() async {
    await initializeDateFormatting('ko_KR', null);
  });
  ```

#### T3-13. health 12.x `sourceId` 항상 빈 문자열 — 기기 판별 전면 실패 (가장 중요)
- **증상**: 모든 기기별 집계(걸음수 Galaxy/COROS, 칼로리, 운동 필터)가 0 또는 빈 목록
- **원인**: `health` 패키지 12.x Android 구현(`HealthPlugin.kt`)에서 `source_id`는 항상 `""`로 하드코딩되어 있음. 실제 패키지명은 `source_name`에 있음.
  ```kotlin
  // HealthPlugin.kt (health-12.2.1)
  "source_id"   to "",                                     // 항상 빈 문자열
  "source_name" to metadata.dataOrigin.packageName,       // 실제 패키지명
  ```
- **해결**: `_toHealthRecord()`에서 `p.sourceId` → `p.sourceName` 으로 변경
  ```dart
  // 변경 전 (잘못됨 — 항상 "" 반환)
  sourceApp: p.sourceId,

  // 변경 후 (정상 — 실제 패키지명)
  sourceApp: p.sourceName,
  ```
- **교훈**: `health` 패키지 업그레이드 시 `HealthPlugin.kt`의 `source_id`/`source_name` 매핑을 반드시 확인할 것. API 문서만으로는 확인 불가 — 소스 직접 검사 필요.

#### T3-14. `ACTIVE_ENERGY_BURNED` 레코드 없음 → 칼로리 항상 0
- **증상**: 홈 화면 칼로리 링차트에 0 표시
- **원인**: 일부 기기/앱은 `ACTIVE_ENERGY_BURNED` 대신 `TOTAL_CALORIES_BURNED`에만 기록
- **해결**: `aggregateToday()`에 폴백 로직 추가
  ```dart
  var calories = d
      .where((r) => r.type == HealthDataType.ACTIVE_ENERGY_BURNED)
      .fold(0.0, (s, r) => s + r.value);
  if (calories == 0) {
    // ACTIVE_ENERGY_BURNED 레코드가 없으면 TOTAL_CALORIES_BURNED로 폴백
    calories = d
        .where((r) => r.type == HealthDataType.TOTAL_CALORIES_BURNED)
        .fold(0.0, (s, r) => s + r.value);
  }
  ```
- **교훈**: Health Connect 칼로리 데이터는 기기·앱마다 기록 타입이 다름. 두 타입 모두 항상 시도할 것.

#### T3-15. 기기별 분리 걸음수·거리가 0 — total도 0이 되는 버그
- **증상**: `galaxySteps + corosSteps`로 total을 계산했더니 둘 다 0일 때 total도 0
- **원인**: T3-13 수정 이전에 deviceName 패턴 매칭이 실패하면 `galaxySteps=0`, `corosSteps=0` → 합산도 0
- **해결**: total은 기기 판별 없이 모든 STEPS/DISTANCE_DELTA 레코드를 합산. 기기별은 표시용 별도 계산.
  ```dart
  // total — 기기 미식별 레코드 포함 (deviceName 매칭 실패 시 0 방지)
  final steps = d
      .where((r) => r.type == HealthDataType.STEPS)
      .fold(0, (s, r) => s + r.value.toInt());

  // 기기별 — 표시용 (미식별 기기는 합산 안 됨)
  final galaxySteps = d
      .where((r) => r.type == HealthDataType.STEPS && isGalaxyDevice(r.deviceName))
      .fold(0, (s, r) => s + r.value.toInt());
  ```
- **교훈**: UI 표시용 기기별 분리와 서비스 집계용 total은 항상 별도 경로로 계산할 것. total을 기기별 합으로 계산하면 미식별 기기 데이터가 유실됨.

#### T3-17. WORKOUT 레코드 칼로리·거리 항상 0 — WorkoutHealthValue vs NumericHealthValue
- **증상**: 운동 탭에서 모든 세션 칼로리가 0, 거리도 0
- **원인**: WORKOUT 타입의 `health` 패키지 value는 `WorkoutHealthValue`이지, `NumericHealthValue`가 아님.
  기존 코드는 `p.value is NumericHealthValue`만 체크하여 WORKOUT 레코드의 value를 항상 0.0으로 처리.
  `WorkoutHealthValue`에는 `totalEnergyBurned`(kcal)과 `totalDistance`(m) 필드가 있음.
- **해결**: `_toHealthRecord()`에 `WorkoutHealthValue` 분기 추가
  ```dart
  } else if (p.value is WorkoutHealthValue) {
    final w = p.value as WorkoutHealthValue;
    value = _workoutTypeToCode(w.workoutActivityType).toDouble(); // 운동 종목 코드
    workoutCalories = (w.totalEnergyBurned ?? 0).toDouble();
    workoutDistanceM = (w.totalDistance ?? 0).toDouble();
  }
  ```
  - `HealthRecord`에 `workoutCalories`, `workoutDistanceM` 필드 추가 (기본값 0)
  - `aggregateToday()`에서 세션 칼로리 우선순위: `workoutCalories > 0 ? workoutCalories : sumCal`
- **주의**: `w.totalEnergyBurned ?? 0` 반환 타입은 `num`, `double` 아님 → `.toDouble()` 필수
- **교훈**: WORKOUT 레코드는 반드시 `WorkoutHealthValue` 분기로 처리. 운동 종목명 자동 생성도 이 value에서 `workoutActivityType` 꺼냄.

#### T3-18. 삼성헬스 소모칼로리(315kcal) vs Health Connect(100kcal) 불일치 — 의도된 차이
- **증상**: 삼성헬스 앱의 "소모 칼로리 315kcal"와 앱 표시 100kcal 불일치
- **조사 결과**: 삼성헬스의 "소모 칼로리" = 운동 세션 칼로리 + 일상 생활 기초대사·활동 칼로리.
  Health Connect에는 운동 세션 기준 `TOTAL_CALORIES_BURNED`만 기록됨 (약 100kcal).
  일상 생활 칼로리(기초대사 포함)는 Health Connect API를 통해 읽을 수 없음.
- **결정**: 현재 방식 유지 (운동 세션 칼로리만 표시). 삼성헬스 내부 값과 다름은 정상.
- **디버깅 방법**: `[RAW]` 로그 블록을 aggregateToday()에 임시 추가하여 중복제거 전 raw 레코드 확인
  ```dart
  debugPrint('[RAW] type=${r.type.name} val=${r.value} src=${r.sourceApp} ${r.dateFrom}~${r.dateTo}');
  ```
  로그 확인 후 삭제할 것 (배포 전 반드시 제거).

#### T3-19. CalorieDonutChart — 홈탭 제거, 운동탭으로 이동 + 세션 카드 연동
- **변경 배경**: 홈탭에 도넛 차트와 운동탭에 세션 목록이 중복. 운동탭으로 통합.
- **구현**:
  1. `calorie_donut_chart.dart`: StatefulWidget → StatelessWidget (외부 제어형으로 전환)
     - `selectedIndex` (int?) + `onSessionSelected` (ValueChanged<int?>) 매개변수 추가
     - 내부 `_selectedIndex` 상태 제거. 탭 이벤트 시 `onSessionSelected` 호출.
  2. `home_screen.dart`: CalorieDonutChart Card, `_galaxyCalories`, `_corosCalories` 상태,
     deduplicateByPriority 호출 블록 모두 제거. `import health/health.dart` 제거.
  3. `workout_screen.dart`: 도넛 차트 추가 + 세션 카드 연동
     - `_selectedWorkoutIndex` 상태 추가 (도넛+카드 공유)
     - `_applyFilter()` 시 `_selectedWorkoutIndex = null` 리셋
     - `_galaxyCalories` / `_corosCalories` getter: `_filtered` 기준 기기별 합산
     - CalorieDonutChart를 막대 그래프 아래, 세션 목록 위에 배치
     - WorkoutCard를 GestureDetector + AnimatedContainer로 감싸 선택 시 기기색 border 표시
- **연동 동작**:
  - 도넛 호(arc) 탭 → 세션 카드 border 하이라이트
  - 세션 카드 탭 → 도넛 호 확대 + 중앙에 세션 상세 표시
  - 탭 필터(전체/Galaxy/COROS) 변경 → 선택 초기화, 도넛도 해당 기기 세션만 표시

#### T3-21. 걸음수·거리 과다 집계 — 폰 내장 만보계 이중 집계
- **증상**: 홈 화면 걸음수 12,000+, Galaxy Watch 7,070 / COROS 0인데 합계가 비정상적으로 높음
- **원인**: `deduplicateByPriority()`에서 Galaxy·COROS가 아닌 "other" 소스
  (폰 내장 만보계 `com.google.android.gms` 등)를 **Galaxy와 겹쳐도 무조건 추가**했기 때문.
  ```dart
  result.addAll(other);  // ← 이중 집계 원인
  ```
- **해결**: `other` 레코드도 COROS와 동일하게 Galaxy 겹침 검사 적용 + 내부 중복 제거
  ```dart
  for (final c in [...coros, ..._removeContainedRecords(other)]) {
    final overlaps = galaxy.any(
      (g) => g.dateFrom.isBefore(c.dateTo) && g.dateTo.isAfter(c.dateFrom),
    );
    if (!overlaps) result.add(c);
  }
  ```
- **수정 파일**: `lib/services/health_service.dart` — `deduplicateByPriority()`

#### T3-22. COROS 걸음수·거리 항상 0 — 삼성헬스 전일 구간 레코드 충돌
- **증상**: COROS 걸음수 331보가 집계되지 않고 0으로 표시
- **원인**: 삼성헬스가 STEPS를 `[00:00~23:59]` 전일 구간 단일 레코드로 기록.
  `deduplicateByPriority()`에서 COROS `[14:00~22:00]` 구간이 Galaxy 전일 구간과
  "겹친다"고 판단돼 제거됨. 실제로는 두 기기가 다른 시간대를 착용.
- **해결**: STEPS·DISTANCE_DELTA는 두 기기가 물리적으로 다른 시간대에 측정한 값이므로
  교차 중복 제거 대신 각각 별도 집계 후 합산.
  COROS는 dedup을 거친 `d` 대신 원본 `records`에서 COROS 내부 중복만 제거 후 집계.
  ```dart
  // Galaxy — dedup 결과(d) 사용 (폰 만보계 이중 집계 방지 적용)
  final galaxySteps = d
      .where((r) => r.type == HealthDataType.STEPS && isGalaxyDevice(r.deviceName))
      .fold(0, (s, r) => s + r.value.toInt());
  // COROS — 원본 records에서 내부 중복만 제거 후 별도 집계
  final corosSteps = _removeContainedRecords(
          records.where((r) => r.type == HealthDataType.STEPS && isCorosDevice(r.deviceName)).toList())
      .fold(0, (s, r) => s + r.value.toInt());
  final steps = galaxySteps + corosSteps;
  ```
  거리(`DISTANCE_DELTA`)도 동일 패턴 적용.
- **주의**: HEART_RATE·CALORIES 등 순간 측정값은 기존 dedup 유지 (동시 측정 시 Galaxy 우선).
- **수정 파일**: `lib/services/health_service.dart` — `aggregateToday()`

#### T3-20. 도넛 차트 내 세션 목록 중복 제거
- **변경 배경**: `calorie_donut_chart.dart` 내부에 세션 목록(`_SessionRow`)이 있었으나,
  운동탭에 `WorkoutCard` 목록이 동일한 내용을 이미 표시 → 중복
- **해결**: `calorie_donut_chart.dart`에서 `_SessionRow` 클래스 및 세션 목록 렌더링 블록 삭제.
  힌트 텍스트("세션 탭 → 상세")도 제거. 세션 없을 때 "오늘 운동 기록 없음" 텍스트만 유지
  (단, 운동탭에서는 `_filtered.isNotEmpty` 조건으로 카드 자체가 숨겨지므로 실제 표시 안 됨).
- **수정 파일**: `lib/widgets/calorie_donut_chart.dart`
- **현재 도넛 차트 구성**: 원형 차트 + 중앙 칼로리 정보만 표시. 세션 목록은 아래 WorkoutCard 목록이 담당.

#### T3-16. 운동탭 기기별 필터 — 빈 목록 반환
- **증상**: Galaxy / COROS 탭 선택 시 운동 세션이 0건으로 표시
- **원인**: 필터 조건 `w.deviceName == 'Galaxy Watch'`처럼 표시용 문자열과 하드 매칭. T3-13 이전에는 deviceName이 원시 패키지명이어서 불일치.
- **해결**: `WorkoutSession`에 `isGalaxyWatch`, `isCoros` getter 추가. 필터에서 패턴 매칭 사용.
  ```dart
  // aggregated_data.dart — WorkoutSession
  bool get isGalaxyWatch {
    final n = deviceName.toLowerCase();
    return n == 'galaxy watch' || n.contains('samsung') || n.contains('shealth');
  }
  bool get isCoros {
    final n = deviceName.toLowerCase();
    return n == 'coros' || n.contains('coros');
  }

  // workout_screen.dart
  case 1: _filtered = _todayWorkouts.where((w) => w.isGalaxyWatch).toList();
  case 2: _filtered = _todayWorkouts.where((w) => w.isCoros).toList();
  ```
- **교훈**: 기기 판별은 항상 패턴 매칭(contains)으로. 표시용 한글 문자열이나 고정 패키지명 하드 매칭은 brittle함.

---

## 데이터 흐름 (전체)

```
Galaxy Watch 8 / COROS PACE 3
         │ BLE 동기화
         ▼
Samsung Health 앱 / COROS 앱 (폰 로컬 저장)
         │ Health Connect API로 기록
         ▼
Android Health Connect (OS 레벨 건강 데이터 저장소)
         │ health 패키지로 읽기
         ▼
HealthService.fetchTodayData()
  └─ _health.getHealthDataFromTypes(startTime: 자정, endTime: now)
  └─ HealthDataPoint → HealthRecord 변환
         │
         ▼
HealthService.deduplicateByPriority()
  1단계: _removeContainedRecords() — 같은 기기 내 포함 관계 제거
  2단계: Galaxy Watch 우선 — 겹치는 시간대의 COROS 데이터 제거
         │
         ▼
HealthService.aggregateToday() / buildTimeline()
         │
         ▼
UI (HomeScreen / WorkoutScreen / TimelineScreen)
```

---

## 중복 제거 로직 상세

### 1단계: 같은 기기 내 포함 관계 제거 (`_removeContainedRecords`)

```
입력: Galaxy Watch STEPS 레코드들
[09:00~09:30] = 450  (30분 집계)
[09:00~09:05] = 120  (5분 세부)
[09:05~09:10] = 89   (5분 세부)
[09:30~10:00] = 380  (30분 집계)

처리:
1. 구간 길이 내림차순 정렬
   → [09:00~09:30]=450, [09:30~10:00]=380, [09:00~09:05]=120, [09:05~09:10]=89
2. [09:00~09:30] 보관
3. [09:30~10:00] → 기존 보관 레코드에 포함 안 됨 → 보관
4. [09:00~09:05] → [09:00~09:30] 에 포함됨 → 제거
5. [09:05~09:10] → [09:00~09:30] 에 포함됨 → 제거

출력: [09:00~09:30]=450, [09:30~10:00]=380 → 합계 830
```

### 2단계: 기기 간 우선순위 제거 (`deduplicateByPriority`)

```
Galaxy Watch STEPS: [08:00~14:00]
COROS STEPS:        [13:00~18:00]

처리: [13:00~14:00] 구간은 Galaxy와 겹침 → COROS 레코드 제거
결과: Galaxy [08:00~14:00] + COROS [14:00~18:00]
```

---

## 색상 & 디자인 상수

| 항목 | 값 |
|------|----|
| Galaxy Watch 색 | `Color(0xFF378ADD)` (파란색) |
| COROS 색 | `Color(0xFF1D9E75)` (초록색) |
| 앱바 배경 | `Color(0xFF378ADD)` |
| 전체 배경 | `Color(0xFFF8F9FA)` |
| 운동 표시 색 (도넛차트) | `Color(0xFFFF6D00)` (주황색) |

---

## 주요 개발 패턴 & 규칙

### 1. 화면 데이터 로딩 패턴

모든 데이터 화면은 다음 패턴을 따름:

```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) => _load());
}

Future<void> _load() async {
  if (!mounted) return;                        // (1) mounted 가드
  setState(() => _loading = true);
  await widget.service.requestPermissions();   // (2) 권한 요청 (checkPermissions X)
  final records = await widget.service.fetchTodayData();
  // ... 집계 처리
  if (!mounted) return;                        // (3) 비동기 후 재확인
  setState(() { /* 결과 저장 */ _loading = false; });
}
```

### 2. Health Connect 권한과 AndroidManifest 동기화

`HealthService._types`에 `HealthDataType.X`를 추가할 때 반드시:
```xml
<!-- AndroidManifest.xml에도 추가 -->
<uses-permission android:name="android.permission.health.READ_X"/>
```

현재 매핑:
| HealthDataType | Manifest 권한 |
|---------------|---------------|
| STEPS | health.READ_STEPS |
| HEART_RATE | health.READ_HEART_RATE |
| ACTIVE_ENERGY_BURNED | health.READ_ACTIVE_CALORIES_BURNED |
| TOTAL_CALORIES_BURNED | health.READ_TOTAL_CALORIES_BURNED |
| SLEEP_* | health.READ_SLEEP |
| BLOOD_OXYGEN | health.READ_OXYGEN_SATURATION |
| WORKOUT | health.READ_EXERCISE |
| DISTANCE_DELTA | health.READ_DISTANCE |
| WEIGHT | health.READ_WEIGHT |
| VO2MAX (미지원) | health.READ_VO2_MAX |

### 3. HealthRecord.deviceName 판별 로직

```dart
// health_data.dart
String get deviceName {
  final src = sourceApp.toLowerCase();
  if (src.contains('samsung') || src.contains('shealth')) return 'Galaxy Watch';
  if (src.contains('coros')) return 'COROS';
  return sourceApp;
}
```

`sourceApp`은 `p.sourceName` (Health Connect `metadata.dataOrigin.packageName`).
삼성헬스: `com.sec.android.app.shealth`, COROS: `com.coros.*` 형태.

> **주의**: `p.sourceId`는 health 12.x Android에서 항상 `""` → 반드시 `p.sourceName` 사용 (T3-13 참고)

기기 판별이 필요한 곳에서는 `HealthService.isGalaxyDevice()` / `HealthService.isCorosDevice()` 정적 헬퍼 사용:
```dart
// health_service.dart
static bool isGalaxyDevice(String deviceName) {
  final n = deviceName.toLowerCase();
  return n == 'galaxy watch' || n.contains('samsung') || n.contains('shealth');
}
static bool isCorosDevice(String deviceName) {
  final n = deviceName.toLowerCase();
  return n == 'coros' || n.contains('coros');
}
```

### 4. CustomPainter 성능 규칙

- `shouldRepaint`에서 List 비교는 반드시 `identical()` 사용 (== 는 항상 재페인트)
- 무거운 계산은 `initState`·`didUpdateWidget`에서 사전계산, `paint()`에서는 그리기만

---

## Phase 4 예정 기능

- 홈 위젯 (Android App Widget)
- 알림 (운동 목표 달성 등)
- Claude API 연동 운동 분석
- 설정 화면 구현 (목표 설정, 알림 설정)

---

## 개발 환경 명령어

```bash
# 앱 실행 (CMD 창에서)
C:\flutter\flutter\bin\flutter.bat run

# 기존 앱 제거 후 재설치 (서명 충돌 시)
adb uninstall com.icarusmook.health_uniapp
C:\flutter\flutter\bin\flutter.bat run

# 정적 분석
C:\flutter\flutter\bin\flutter.bat analyze

# 테스트 실행
C:\flutter\flutter\bin\flutter.bat test

# 앱 실행 중 인터랙션 (flutter run 실행 중인 CMD 창에서)
r  → 핫 리로드
R  → 핫 리스타트
q  → 종료
```

> **WSL vs CMD**: `flutter run` 후 `r/R/q` 인터랙션 키는 반드시 `flutter run`이 실행 중인 **CMD 창**에서 직접 입력. WSL 터미널에서는 인터랙션 불가.
