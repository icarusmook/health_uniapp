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
│   └── aggregated_data.dart        # TodaySummary, WorkoutSession, SleepSummary,
│                                    #   TimelineEvent, 운동명 헬퍼
├── services/
│   └── health_service.dart         # Health Connect 연동 전담 (싱글톤)
├── screens/
│   ├── home_screen.dart            # 화면1: 오늘 요약
│   ├── workout_screen.dart         # 화면2: 운동 기록
│   ├── timeline_screen.dart        # 화면3: 하루 타임라인
│   └── settings_screen.dart        # 화면4: 설정 (Phase 4 예정)
└── widgets/
    ├── device_legend.dart           # 기기 출처 범례 (파란점/초록점)
    ├── metric_card.dart             # 지표 카드 (걸음수·거리·심박·페이스)
    ├── calorie_ring_chart.dart      # 칼로리 도넛 링 차트
    ├── sleep_card.dart              # 수면 카드
    ├── weekly_bar_chart.dart        # 주간 운동 막대 차트
    ├── workout_card.dart            # 운동 세션 카드
    ├── donut_timeline_chart.dart    # 24시간 도넛 차트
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
| `home_screen.dart` | 칼로리 링차트, 4개 지표 그리드, 수면 카드, SpO2/VO2Max |
| `workout_screen.dart` | 탭 필터(전체/Galaxy/COROS), 주간 막대그래프, 오늘 운동 목록 |
| `timeline_screen.dart` | 시간순 이벤트 목록, 24시간 도넛 차트 |
| `settings_screen.dart` | 플레이스홀더 (Phase 4 예정) |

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
String get deviceName {
  if (sourceApp.toLowerCase().contains('samsung')) return 'Galaxy Watch';
  if (sourceApp.toLowerCase().contains('coros')) return 'COROS';
  return sourceApp;
}
```

`sourceApp`은 Health Connect의 `sourceId` (앱 패키지명). 삼성헬스는 `com.samsung.*` 형태.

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
