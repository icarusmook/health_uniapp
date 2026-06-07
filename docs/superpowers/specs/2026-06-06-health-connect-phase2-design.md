# Phase 2 — Health Connect 연동 설계 문서

**목표:** `health` 패키지를 통해 Android Health Connect에서 Galaxy Watch / COROS 데이터를 읽어오는 데이터 레이어 구축. UI 없음, 콘솔 출력으로 데이터 수신 확인.

**범위:** 권한 요청 + 데이터 읽기 서비스 레이어. UI는 Phase 3에서 추가.

---

## 파일 구조

```
lib/
├── services/
│   └── health_service.dart      # Health Connect 연동 전담 서비스
├── models/
│   └── health_data.dart         # HealthRecord 데이터 모델
└── main.dart                    # 서비스 호출 및 콘솔 출력 (수정)

android/app/
├── src/main/AndroidManifest.xml # Health Connect 권한 선언 (수정)
└── build.gradle                 # minSdkVersion 26 설정 (수정)

pubspec.yaml                     # health, url_launcher 패키지 추가 (수정)
```

---

## 데이터 모델 (`lib/models/health_data.dart`)

```dart
import 'package:health/health.dart';

class HealthRecord {
  final HealthDataType type;   // 데이터 종류
  final double value;          // 측정값
  final String unit;           // 단위 (steps, bpm, kcal 등)
  final DateTime dateFrom;     // 측정 시작 시각
  final DateTime dateTo;       // 측정 종료 시각
  final String sourceApp;      // 출처 앱 이름 (Samsung Health / COROS)
}
```

`sourceApp`은 `health` 패키지의 `HealthDataPoint.sourceId`에서 추출. Galaxy Watch 데이터는 `"com.samsung.health"` 포함, COROS는 `"com.coros"` 포함.

---

## HealthService API (`lib/services/health_service.dart`)

### 공개 메서드

```dart
class HealthService {
  // Health Connect 설치 여부 확인
  Future<bool> isHealthConnectAvailable();

  // 11개 데이터 타입 권한 한번에 요청
  // 반환: true = 모든 권한 허용, false = 일부 또는 전체 거부
  Future<bool> requestPermissions();

  // 오늘 00:00 ~ 현재 시각 기준 데이터 읽기
  // 반환: 읽어온 HealthRecord 리스트 (없으면 빈 리스트)
  Future<List<HealthRecord>> fetchTodayData();
}
```

### 읽어오는 데이터 타입 (11개)

| HealthDataType | 주 출처 | 단위 |
|----------------|---------|------|
| STEPS | Galaxy Watch | steps |
| HEART_RATE | 양쪽 | bpm |
| ACTIVE_ENERGY_BURNED | 양쪽 | kcal |
| TOTAL_CALORIES_BURNED | 양쪽 | kcal |
| SLEEP_ASLEEP | Galaxy Watch | min |
| SLEEP_DEEP | Galaxy Watch | min |
| SLEEP_REM | Galaxy Watch | min |
| BLOOD_OXYGEN | Galaxy Watch | % |
| WORKOUT | 양쪽 | min |
| WEIGHT | 수동 입력 | kg |
| VO2MAX | COROS | mL/kg/min |

### 내부 구현 상세

- `Health()` 인스턴스는 싱글톤으로 관리
- `isHealthConnectAvailable()`: `Health().getHealthConnectSdkStatus()` 사용
- `requestPermissions()`: `Health().requestAuthorization(types)` 사용
- `fetchTodayData()`: 오늘 자정 00:00:00 ~ `DateTime.now()` 범위로 조회
- `HealthDataPoint` → `HealthRecord` 변환 시 `sourceId` 문자열로 출처 기기 판별

---

## Health Connect 미설치 처리

```
앱 시작
  → isHealthConnectAvailable() == false
  → AlertDialog 표시:
      제목: "Health Connect 필요"
      내용: "이 앱은 Android Health Connect가 필요합니다."
      버튼: "설치하기" → url_launcher로 Play Store 열기
            "취소" → 앱 종료
```

Play Store URL: `https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata`

---

## Android 설정

### `android/app/build.gradle`

```gradle
defaultConfig {
    minSdkVersion 26   // Health Connect 최소 요구사항
}
```

### `android/app/src/main/AndroidManifest.xml`

`<manifest>` 태그 아래에 권한 선언 추가:

```xml
<uses-permission android:name="android.permission.health.READ_STEPS"/>
<uses-permission android:name="android.permission.health.READ_HEART_RATE"/>
<uses-permission android:name="android.permission.health.READ_ACTIVE_CALORIES_BURNED"/>
<uses-permission android:name="android.permission.health.READ_TOTAL_CALORIES_BURNED"/>
<uses-permission android:name="android.permission.health.READ_SLEEP"/>
<uses-permission android:name="android.permission.health.READ_OXYGEN_SATURATION"/>
<uses-permission android:name="android.permission.health.READ_EXERCISE"/>
<uses-permission android:name="android.permission.health.READ_WEIGHT"/>
<uses-permission android:name="android.permission.health.READ_VO2_MAX"/>
```

`<application>` 태그 안에 Health Connect 권한 화면 연결 추가:

```xml
<activity
    android:name="androidx.health.connect.client.PermissionController"
    android:exported="true">
    <intent-filter>
        <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"/>
    </intent-filter>
</activity>
```

---

## pubspec.yaml 패키지 추가

```yaml
dependencies:
  health: ^12.0.0       # Health Connect 공식 지원
  url_launcher: ^6.0.0  # Play Store 링크 열기
```

---

## main.dart 실행 흐름 (Phase 2)

```
앱 시작 (initState)
  ↓
isHealthConnectAvailable()
  → false: AlertDialog → Play Store / 앱 종료
  → true ↓
requestPermissions()
  → false: "권한이 필요합니다" SnackBar 표시
  → true ↓
fetchTodayData()
  → 결과를 debugPrint로 콘솔 출력
  → "[Samsung Health] STEPS: 4321.0 steps  08:00~18:00"
  → "[COROS] WORKOUT: 45.0 min  17:00~17:45"
  → "[Samsung Health] HEART_RATE: 72.0 bpm  10:30~10:30"
  → 화면에는 "데이터 로드 완료: N건" 텍스트만 표시
```

---

## 완료 기준

- `flutter run` 실행 시 Health Connect 권한 요청 다이얼로그 표시
- 권한 허용 후 VS Code 디버그 콘솔에 오늘 건강 데이터 1건 이상 출력
- Galaxy Watch / COROS 출처가 구분되어 출력됨
