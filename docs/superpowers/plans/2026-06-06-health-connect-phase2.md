# Phase 2 — Health Connect 연동 구현 플랜

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `health` 패키지로 Android Health Connect에서 Galaxy Watch / COROS 건강 데이터를 읽어와 콘솔에 출력하는 데이터 레이어 구축

**Architecture:** HealthService 싱글톤이 Health Connect 연동 전담. HealthRecord 모델이 raw HealthDataPoint를 앱 도메인 객체로 변환. main.dart는 서비스를 호출하고 결과 건수만 화면에 표시.

**Tech Stack:** Flutter 3.44.1, health ^12.0.0, url_launcher ^6.0.0, Android Health Connect SDK, Kotlin DSL Gradle

---

## 파일 맵

| 파일 | 작업 |
|------|------|
| `pubspec.yaml` | health, url_launcher 패키지 추가 |
| `lib/models/health_data.dart` | 새로 생성 — HealthRecord 모델 |
| `lib/services/health_service.dart` | 새로 생성 — Health Connect 연동 서비스 |
| `lib/main.dart` | 전체 교체 — HealthService 호출 + 결과 표시 |
| `android/app/build.gradle.kts` | minSdk 26으로 변경 |
| `android/app/src/main/AndroidManifest.xml` | Health Connect 권한 + queries 추가 |
| `test/health_record_test.dart` | 새로 생성 — HealthRecord 단위 테스트 |

---

## Task 1: 패키지 추가

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: pubspec.yaml에 패키지 추가**

  `dependencies:` 섹션을 아래와 같이 수정:

  ```yaml
  dependencies:
    flutter:
      sdk: flutter
    cupertino_icons: ^1.0.8
    health: ^12.0.0        # Health Connect 연동
    url_launcher: ^6.0.0   # Play Store 링크 열기
  ```

- [ ] **Step 2: 패키지 설치**

  PowerShell (프로젝트 루트):
  ```powershell
  flutter pub get
  ```

  예상 출력:
  ```
  Resolving dependencies...
  + health 12.x.x
  + url_launcher 6.x.x
  Changed 10 dependencies!
  ```

- [ ] **Step 3: 커밋**

  ```powershell
  git add pubspec.yaml pubspec.lock
  git commit -m "chore: health, url_launcher 패키지 추가"
  ```

---

## Task 2: HealthRecord 모델 생성

**Files:**
- Create: `lib/models/health_data.dart`
- Create: `test/health_record_test.dart`

- [ ] **Step 1: 테스트 파일 작성**

  `test/health_record_test.dart` 생성:

  ```dart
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
  ```

- [ ] **Step 2: 테스트 실패 확인**

  ```powershell
  flutter test test/health_record_test.dart
  ```

  예상 출력:
  ```
  Error: Cannot find package 'health_uniapp/models/health_data.dart'
  ```

- [ ] **Step 3: HealthRecord 모델 구현**

  `lib/models/health_data.dart` 생성:

  ```dart
  import 'package:health/health.dart';

  /// Health Connect에서 읽어온 건강 데이터 단일 레코드
  class HealthRecord {
    final HealthDataType type;
    final double value;
    final String unit;
    final DateTime dateFrom;
    final DateTime dateTo;
    final String sourceApp; // Health Connect 출처 앱 패키지명

    const HealthRecord({
      required this.type,
      required this.value,
      required this.unit,
      required this.dateFrom,
      required this.dateTo,
      required this.sourceApp,
    });

    /// sourceApp 패키지명으로 기기 이름 판별
    String get deviceName {
      if (sourceApp.toLowerCase().contains('samsung')) return 'Galaxy Watch';
      if (sourceApp.toLowerCase().contains('coros')) return 'COROS';
      return sourceApp;
    }

    @override
    String toString() {
      final from =
          '${dateFrom.hour}:${dateFrom.minute.toString().padLeft(2, '0')}';
      final to = '${dateTo.hour}:${dateTo.minute.toString().padLeft(2, '0')}';
      return '[$deviceName] ${type.name}: $value $unit  $from~$to';
    }
  }
  ```

- [ ] **Step 4: 테스트 통과 확인**

  ```powershell
  flutter test test/health_record_test.dart
  ```

  예상 출력:
  ```
  00:01 +4: All tests passed!
  ```

- [ ] **Step 5: 커밋**

  ```powershell
  git add lib/models/health_data.dart test/health_record_test.dart
  git commit -m "feat: HealthRecord 모델 추가"
  ```

---

## Task 3: HealthService 구현

**Files:**
- Create: `lib/services/health_service.dart`

- [ ] **Step 1: HealthService 파일 생성**

  `lib/services/health_service.dart` 생성:

  ```dart
  import 'package:health/health.dart';
  import '../models/health_data.dart';

  /// Android Health Connect 연동 전담 서비스 (싱글톤)
  class HealthService {
    static final HealthService _instance = HealthService._internal();
    factory HealthService() => _instance;
    HealthService._internal();

    final Health _health = Health();

    /// 읽어올 데이터 타입 목록 (CLAUDE.md 기준 11개)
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
      HealthDataType.VO2MAX,
    ];

    /// Health Connect SDK 상태 확인
    /// - sdkAvailable: 정상 사용 가능 (Android 14+ 내장 포함)
    /// - sdkUnavailable: 미설치 (구형 Android, Play Store 설치 필요)
    /// - sdkNotSupported: 기기 미지원 (Android 8 미만)
    Future<HealthConnectSdkStatus> getHealthConnectStatus() async {
      return await _health.getHealthConnectSdkStatus();
    }

    /// 11개 타입에 대한 읽기 권한 한번에 요청
    Future<bool> requestPermissions() async {
      return await _health.requestAuthorization(_types);
    }

    /// 오늘 00:00 ~ 현재 시각 데이터 읽기
    Future<List<HealthRecord>> fetchTodayData() async {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      final points = await _health.getHealthDataFromTypes(
        startTime: midnight,
        endTime: now,
        types: _types,
      );

      return points.map(_toHealthRecord).toList();
    }

    /// HealthDataPoint → HealthRecord 변환
    HealthRecord _toHealthRecord(HealthDataPoint p) {
      final value = p.value is NumericHealthValue
          ? (p.value as NumericHealthValue).numericValue.toDouble()
          : 0.0;

      return HealthRecord(
        type: p.type,
        value: value,
        unit: p.unit.name,
        dateFrom: p.dateFrom,
        dateTo: p.dateTo,
        sourceApp: p.sourceId,
      );
    }
  }
  ```

- [ ] **Step 2: 분석 오류 없는지 확인**

  ```powershell
  flutter analyze lib/services/health_service.dart
  ```

  예상 출력:
  ```
  No issues found!
  ```

- [ ] **Step 3: 커밋**

  ```powershell
  git add lib/services/health_service.dart
  git commit -m "feat: HealthService 구현 (Health Connect 연동)"
  ```

---

## Task 4: AndroidManifest.xml 수정

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`

- [ ] **Step 1: AndroidManifest.xml 전체 교체**

  `android/app/src/main/AndroidManifest.xml` 내용을 아래로 교체:

  ```xml
  <manifest xmlns:android="http://schemas.android.com/apk/res/android">

      <!-- Health Connect 읽기 권한 선언 -->
      <uses-permission android:name="android.permission.health.READ_STEPS"/>
      <uses-permission android:name="android.permission.health.READ_HEART_RATE"/>
      <uses-permission android:name="android.permission.health.READ_ACTIVE_CALORIES_BURNED"/>
      <uses-permission android:name="android.permission.health.READ_TOTAL_CALORIES_BURNED"/>
      <uses-permission android:name="android.permission.health.READ_SLEEP"/>
      <uses-permission android:name="android.permission.health.READ_OXYGEN_SATURATION"/>
      <uses-permission android:name="android.permission.health.READ_EXERCISE"/>
      <uses-permission android:name="android.permission.health.READ_WEIGHT"/>
      <uses-permission android:name="android.permission.health.READ_VO2_MAX"/>

      <application
          android:label="health_uniapp"
          android:name="${applicationName}"
          android:icon="@mipmap/ic_launcher">
          <activity
              android:name=".MainActivity"
              android:exported="true"
              android:launchMode="singleTop"
              android:taskAffinity=""
              android:theme="@style/LaunchTheme"
              android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
              android:hardwareAccelerated="true"
              android:windowSoftInputMode="adjustResize">
              <meta-data
                android:name="io.flutter.embedding.android.NormalTheme"
                android:resource="@style/NormalTheme"
                />
              <intent-filter>
                  <action android:name="android.intent.action.MAIN"/>
                  <category android:name="android.intent.category.LAUNCHER"/>
              </intent-filter>
          </activity>

          <!-- Health Connect 권한 설정 화면 연결 -->
          <activity
              android:name="androidx.health.connect.client.PermissionController"
              android:exported="true">
              <intent-filter>
                  <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"/>
              </intent-filter>
          </activity>

          <meta-data
              android:name="flutterEmbedding"
              android:value="2" />
      </application>

      <!-- Health Connect 앱 존재 여부 쿼리 허용 -->
      <queries>
          <package android:name="com.google.android.apps.healthdata" />
          <intent>
              <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />
          </intent>
          <intent>
              <action android:name="android.intent.action.PROCESS_TEXT"/>
              <data android:mimeType="text/plain"/>
          </intent>
      </queries>
  </manifest>
  ```

- [ ] **Step 2: 커밋**

  ```powershell
  git add android/app/src/main/AndroidManifest.xml
  git commit -m "feat: Health Connect 권한 선언 추가"
  ```

---

## Task 5: build.gradle.kts minSdk 변경

**Files:**
- Modify: `android/app/build.gradle.kts:22`

- [ ] **Step 1: minSdk 값 변경**

  `android/app/build.gradle.kts`의 `defaultConfig` 블록에서:

  ```kotlin
  // 변경 전
  minSdk = flutter.minSdkVersion

  // 변경 후
  minSdk = 26  // Health Connect 최소 요구사항 (Android 8.0)
  ```

- [ ] **Step 2: 빌드 확인**

  ```powershell
  flutter build apk --debug
  ```

  예상 출력 (마지막 줄):
  ```
  ✓ Built build\app\outputs\flutter-apk\app-debug.apk
  ```

- [ ] **Step 3: 커밋**

  ```powershell
  git add android/app/build.gradle.kts
  git commit -m "chore: minSdk 26으로 상향 (Health Connect 요구사항)"
  ```

---

## Task 6: main.dart 교체

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: main.dart 전체 교체**

  `lib/main.dart` 내용을 아래로 교체:

  ```dart
  import 'package:flutter/material.dart';
  import 'package:health/health.dart' show HealthConnectSdkStatus;
  import 'package:url_launcher/url_launcher.dart';
  import 'services/health_service.dart';
  import 'models/health_data.dart';

  void main() {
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
        ),
        home: const HealthCheckScreen(),
      );
    }
  }

  /// Phase 2 확인용 화면 — Health Connect 연결 및 데이터 읽기 결과 표시
  class HealthCheckScreen extends StatefulWidget {
    const HealthCheckScreen({super.key});

    @override
    State<HealthCheckScreen> createState() => _HealthCheckScreenState();
  }

  class _HealthCheckScreenState extends State<HealthCheckScreen> {
    final _service = HealthService();
    String _status = '초기화 중...';
    int _recordCount = 0;

    @override
    void initState() {
      super.initState();
      _initialize();
    }

    Future<void> _initialize() async {
      // Health Connect 상태 확인
      // Galaxy S23 (Android 14+)은 시스템 내장이므로 sdkAvailable 반환
      final hcStatus = await _service.getHealthConnectStatus();
      if (hcStatus == HealthConnectSdkStatus.sdkNotSupported) {
        setState(() => _status = '이 기기는 Health Connect를 지원하지 않습니다.\n(Android 8.0 이상 필요)');
        return;
      }
      if (hcStatus == HealthConnectSdkStatus.sdkUnavailable) {
        // 구형 Android에서 Health Connect 미설치 시에만 표시
        if (!mounted) return;
        _showInstallDialog();
        return;
      }

      setState(() => _status = '권한 요청 중...');

      // 권한 요청
      final granted = await _service.requestPermissions();
      if (!granted) {
        setState(() => _status = '권한이 거부되었습니다.\n설정에서 Health Connect 권한을 허용해 주세요.');
        return;
      }

      setState(() => _status = '데이터 읽는 중...');

      // 오늘 데이터 읽기
      final List<HealthRecord> records = await _service.fetchTodayData();

      // 콘솔에 상세 출력
      debugPrint('=== Health Connect 데이터 (${records.length}건) ===');
      for (final r in records) {
        debugPrint(r.toString());
      }
      debugPrint('=== 출력 완료 ===');

      setState(() {
        _recordCount = records.length;
        _status = '데이터 로드 완료';
      });
    }

    // 구형 Android 기기에서 Health Connect 미설치 시에만 호출됨
    // Galaxy S23 (Android 14+)은 시스템 내장이므로 이 다이얼로그가 뜨지 않음
    void _showInstallDialog() {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Health Connect 필요'),
          content: const Text('이 앱은 Android Health Connect가 필요합니다.\nPlay Store에서 설치해 주세요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () async {
                await launchUrl(
                  Uri.parse(
                    'https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata',
                  ),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: const Text('설치하기'),
            ),
          ],
        ),
      );
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Health Unify — Phase 2 확인'),
          backgroundColor: const Color(0xFF378ADD),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_status == '데이터 로드 완료') ...[
                const Icon(Icons.check_circle, color: Color(0xFF1D9E75), size: 64),
                const SizedBox(height: 16),
                Text('$_recordCount건 수신 완료',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('VS Code 디버그 콘솔에서 상세 내용 확인',
                    style: TextStyle(color: Colors.grey)),
              ] else ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(_status, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      );
    }
  }
  ```

- [ ] **Step 2: 분석 오류 확인**

  ```powershell
  flutter analyze lib/
  ```

  예상 출력:
  ```
  No issues found!
  ```

- [ ] **Step 3: 커밋**

  ```powershell
  git add lib/main.dart
  git commit -m "feat: Health Connect 데이터 읽기 확인 화면 구현"
  ```

---

## Task 7: 실기기 실행 및 데이터 확인

- [ ] **Step 1: 전체 테스트 통과 확인**

  ```powershell
  flutter test
  ```

  예상 출력:
  ```
  00:01 +4: All tests passed!
  ```

- [ ] **Step 2: Galaxy S23에서 실행**

  USB 연결 확인 후:
  ```powershell
  flutter run
  ```

  Galaxy S23 화면에서:
  1. "권한 요청 중..." 표시
  2. Health Connect 권한 요청 다이얼로그 팝업 → **모두 허용**
  3. "데이터 로드 완료 N건" 화면 표시

- [ ] **Step 3: 콘솔 출력 확인**

  VS Code 디버그 콘솔 (View → Output → Debug Console)에서 아래 형식 확인:
  ```
  === Health Connect 데이터 (N건) ===
  [Galaxy Watch] STEPS: 4321.0 steps  00:00~18:30
  [Galaxy Watch] HEART_RATE: 72.0 bpm  08:15~08:15
  [COROS] WORKOUT: 45.0 min  17:00~17:45
  === 출력 완료 ===
  ```

  > 데이터가 0건이면: Galaxy Watch / COROS가 오늘 데이터를 Samsung Health에 동기화했는지 확인.
  > Samsung Health 앱 열기 → 동기화 버튼 → 재시도.

- [ ] **Step 4: 최종 커밋**

  ```powershell
  git add .
  git commit -m "feat: Phase 2 완료 — Health Connect 데이터 읽기 검증"
  ```

---

## 트러블슈팅

| 증상 | 원인 | 해결 |
|------|------|------|
| `health` 패키지 컴파일 오류 | minSdk < 26 | Task 5 확인 |
| 권한 요청 다이얼로그 안 뜸 | Health Connect 미설치 | 기기에서 Health Connect 앱 설치 |
| 데이터 0건 | 삼성헬스 동기화 미완료 | Samsung Health 앱 → 수동 동기화 |
| `HealthConnectSdkStatus` 없음 | health 패키지 버전 낮음 | `flutter pub upgrade health` |
| `NumericHealthValue` 없음 | health 패키지 버전 낮음 | `flutter pub upgrade health` |
