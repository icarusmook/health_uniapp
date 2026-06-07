# Flutter 개발 환경 설정 + Galaxy S23 USB 디버깅 연결

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Windows에서 Flutter SDK 설치부터 Galaxy S23 USB 디버깅 연결까지 완료하여 `flutter run` 명령으로 실기기에서 앱이 실행되는 상태 만들기

**Architecture:** Windows 네이티브 Flutter SDK + Android Studio(SDK 전용) + VS Code(IDE) 조합. WSL2 환경이지만 Flutter/Android 개발은 Windows 네이티브에서 진행 (USB 디버깅 호환성 문제 회피)

**Tech Stack:** Flutter SDK (Windows), Android SDK (via Android Studio), VS Code + Flutter Extension, ADB (Android Debug Bridge), Samsung Galaxy S23 (Android 14+)

---

## 전제 조건

- OS: Windows 10/11 (AMD64) — 확인됨
- 사용자 홈: `C:\Users\icaru`
- 프로젝트 경로: `D:\AI_Claude\pjt\health_uniapp`
- VS Code: 미설치 (이 플랜에서 설치)
- Flutter SDK: 미설치
- Android Studio: 미설치

---

## 파일/디렉토리 구조

```
C:\flutter\              ← Flutter SDK 설치 위치
C:\Users\icaru\AppData\Local\Android\Sdk\   ← Android SDK (Android Studio 자동 설치)
D:\AI_Claude\pjt\health_uniapp\
  ├── CLAUDE.md
  ├── pubspec.yaml        ← Task 7에서 생성
  ├── lib\
  │   └── main.dart       ← Task 7에서 생성
  └── docs\
      └── superpowers\
          └── plans\
              └── 2026-06-06-flutter-dev-environment-setup.md  (이 파일)
```

---

## Task 1: VS Code 설치

- [ ] **Step 1: VS Code 다운로드**

  브라우저에서 `https://code.visualstudio.com/Download` 열기
  → **Windows x64 System Installer** 클릭 (.exe 다운로드)

- [ ] **Step 2: VS Code 설치**

  다운로드된 `VSCodeSetup-x64-*.exe` 실행
  설치 옵션에서 아래 두 항목 **반드시 체크**:
  - `Add "Open with Code" action to Windows Explorer file context menu`
  - `Add to PATH (requires shell restart)`

  → Install 클릭 후 완료 대기

- [ ] **Step 3: 설치 확인**

  새 PowerShell 창 열고 실행:
  ```powershell
  code --version
  ```
  예상 출력:
  ```
  1.9x.x
  xxxxxxxx
  x64
  ```

---

## Task 2: Flutter SDK 다운로드 & 설치

**파일:** `C:\flutter\` (새로 생성)

- [ ] **Step 1: Flutter SDK 다운로드**

  브라우저에서 `https://docs.flutter.dev/get-started/install/windows/mobile` 열기
  → **"Download Flutter SDK"** 버튼 클릭 (`flutter_windows_x.x.x-stable.zip`, 약 1.2GB)

- [ ] **Step 2: SDK 압축 해제**

  다운로드된 zip 파일을 **`C:\flutter`** 에 압축 해제
  (탐색기에서 zip 우클릭 → "여기에 압축 풀기")

  결과 확인: `C:\flutter\flutter\bin\flutter.bat` 파일이 존재해야 함

  > 경로에 공백, 한글, 특수문자 없어야 함. `C:\Program Files\flutter` 금지.

- [ ] **Step 3: 시스템 PATH에 Flutter 추가**

  PowerShell을 **관리자 권한으로** 실행 (시작 메뉴 → PowerShell 우클릭 → "관리자 권한으로 실행"):
  ```powershell
  [System.Environment]::SetEnvironmentVariable(
    "Path",
    [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";C:\flutter\flutter\bin",
    "Machine"
  )
  ```

  적용 확인:
  ```powershell
  [System.Environment]::GetEnvironmentVariable("Path", "Machine") | Select-String "flutter"
  ```
  예상 출력: `...;C:\flutter\flutter\bin`

- [ ] **Step 4: 새 PowerShell에서 Flutter 확인**

  **새** PowerShell 창 열고:
  ```powershell
  flutter --version
  ```
  예상 출력:
  ```
  Flutter 3.x.x • channel stable • https://github.com/flutter/flutter.git
  Framework • revision xxxxxxxx
  Engine • revision xxxxxxxx
  Tools • Dart x.x.x • DevTools x.x.x
  ```

---

## Task 3: Android Studio 설치 (Android SDK 전용)

> Android Studio는 IDE로 사용하지 않고, Android SDK / cmdline-tools / ADB 설치 목적으로만 사용.

- [ ] **Step 1: Android Studio 다운로드**

  브라우저에서 `https://developer.android.com/studio` 열기
  → **Download Android Studio** 클릭 (`.exe` 인스톨러)

- [ ] **Step 2: Android Studio 설치**

  다운로드된 `.exe` 실행
  - "Android Virtual Device" 체크 해제 가능 (실기기 사용이므로 에뮬레이터 불필요)
  - 기본 설치 경로 유지: `C:\Program Files\Android\Android Studio`
  → Install → 완료 후 "Start Android Studio" 체크 해제하고 Finish

- [ ] **Step 3: Android Studio 최초 설정 (SDK 설치)**

  Android Studio 실행 → "Do not import settings" 선택
  Setup Wizard 진행:
  - Installation Type: **Standard** 선택 → Next
  - UI Theme: 선호 테마 → Next
  - Verify Settings 화면 내용 확인 → **Finish**
  - SDK 컴포넌트 다운로드 완료 대기 (약 1~2GB)
  → Finish

  SDK 기본 설치 경로: `C:\Users\icaru\AppData\Local\Android\Sdk`

- [ ] **Step 4: cmdline-tools 설치 확인**

  Android Studio 실행 상태에서:
  상단 메뉴 → **Tools** → **SDK Manager**
  → **SDK Tools** 탭 → "Android SDK Command-line Tools (latest)" 체크 확인
  → 체크 안 돼 있으면 체크 후 **OK** → 설치

- [ ] **Step 5: Android SDK PATH 설정**

  PowerShell (관리자 권한):
  ```powershell
  # ANDROID_HOME 환경변수 설정
  [System.Environment]::SetEnvironmentVariable(
    "ANDROID_HOME",
    "C:\Users\icaru\AppData\Local\Android\Sdk",
    "User"
  )

  # PATH에 platform-tools(ADB) 추가
  $current = [System.Environment]::GetEnvironmentVariable("Path", "User")
  [System.Environment]::SetEnvironmentVariable(
    "Path",
    $current + ";C:\Users\icaru\AppData\Local\Android\Sdk\platform-tools",
    "User"
  )
  ```

- [ ] **Step 6: ADB 확인**

  **새** PowerShell 창:
  ```powershell
  adb version
  ```
  예상 출력:
  ```
  Android Debug Bridge version 1.0.41
  Version 35.x.x-xxxxxxx
  Installed as C:\Users\icaru\AppData\Local\Android\Sdk\platform-tools\adb.exe
  ```

---

## Task 4: Android SDK 라이선스 동의

- [ ] **Step 1: 라이선스 전체 동의**

  PowerShell:
  ```powershell
  flutter doctor --android-licenses
  ```
  각 라이선스 항목마다 `y` 입력 후 Enter. (총 5~8개)

  완료 후 예상 출력:
  ```
  All SDK package licenses accepted.
  ```

- [ ] **Step 2: Flutter Doctor 전체 확인**

  ```powershell
  flutter doctor
  ```
  목표 상태 (Android 개발 기준):
  ```
  [✓] Flutter (Channel stable, 3.x.x)
  [✓] Windows Version
  [✓] Android toolchain - develop for Android devices (Android SDK version 35.x)
  [!] Visual Studio  ← Windows 앱 미개발이므로 무시 OK
  [✓] VS Code (version 1.9x)
  [✓] Connected device
  [✓] Network resources
  ```

  > "Android Studio" 항목이 `[!]`이어도 "Android toolchain"이 `[✓]`이면 진행 가능.

---

## Task 5: VS Code Flutter 확장 설치

- [ ] **Step 1: Flutter 확장 설치**

  VS Code 열기 → Extensions (Ctrl+Shift+X)
  → 검색: `Flutter`
  → **Flutter** (by Dart Code) → **Install**
  (Dart 확장도 자동 함께 설치됨)

- [ ] **Step 2: Flutter SDK 경로 확인**

  VS Code에서 Ctrl+Shift+P → `Flutter: Change SDK` 검색
  → `C:\flutter\flutter` 경로 자동 인식 확인

  자동 인식 안 될 경우:
  Ctrl+Shift+P → `Preferences: Open User Settings (JSON)` → 아래 추가:
  ```json
  {
    "dart.flutterSdkPath": "C:\\flutter\\flutter"
  }
  ```

- [ ] **Step 3: VS Code에서 Flutter Doctor 실행**

  Ctrl+Shift+P → `Flutter: Run Flutter Doctor`
  → 터미널에 Task 4 Step 2와 동일한 결과 확인

---

## Task 6: Galaxy S23 USB 디버깅 활성화

**Galaxy S23 기기에서 직접 조작**

- [ ] **Step 1: 개발자 옵션 활성화**

  1. **설정** → **휴대전화 정보** → **소프트웨어 정보**
  2. **빌드 번호** 를 **7번 연속 탭**
  3. PIN/패턴 입력 (잠금 설정된 경우)
  4. "개발자 모드가 활성화되었습니다" 토스트 메시지 확인

- [ ] **Step 2: USB 디버깅 켜기**

  1. **설정** → **개발자 옵션** (설정 최하단 또는 일반 관리 내)
  2. **USB 디버깅** 토글 → **켬**
  3. 경고 팝업 → **확인**

- [ ] **Step 3: USB 연결 및 인증**

  1. USB 케이블로 Galaxy S23과 PC 연결 (데이터 전송 지원 케이블 필요)
  2. 폰 알림 바 → USB 연결 방식 → **파일 전송(MTP)** 선택
  3. 폰 화면에 "USB 디버깅을 허용하시겠습니까?" 팝업 → **이 컴퓨터에서 항상 허용** 체크 → **허용**

- [ ] **Step 4: ADB 기기 인식 확인**

  PowerShell:
  ```powershell
  adb devices
  ```
  예상 출력:
  ```
  List of devices attached
  RFXXXXXXXX      device
  ```

  > `unauthorized` 뜨면: 폰에서 디버깅 허용 팝업 재확인
  > 아무것도 안 뜨면: `adb kill-server && adb start-server && adb devices` 재시도

---

## Task 7: Flutter 프로젝트 생성 및 실기기 실행

- [ ] **Step 1: 프로젝트 생성**

  PowerShell:
  ```powershell
  cd D:\AI_Claude\pjt\health_uniapp
  flutter create . --project-name health_uniapp --org com.icarusmook --platforms android
  ```
  예상 출력:
  ```
  Creating project health_uniapp...
  Running "flutter pub get" in health_uniapp...
  Wrote 74 files.
  All done!
  ```

- [ ] **Step 2: VS Code로 프로젝트 열기**

  ```powershell
  code D:\AI_Claude\pjt\health_uniapp
  ```
  VS Code 열리면 하단 상태바에서 기기 선택기 → `SM-S911 (Galaxy S23)` 선택

- [ ] **Step 3: 실기기에서 앱 실행**

  VS Code 터미널 (Ctrl+`):
  ```powershell
  flutter run
  ```
  예상 출력:
  ```
  Launching lib/main.dart on SM-S911N in debug mode...
  ✓ Built build\app\outputs\flutter-apk\app-debug.apk
  Installing build\app\outputs\flutter-apk\app-debug.apk...
  Syncing files to device SM-S911N...
  Flutter run key commands.
  r Hot reload.
  R Hot restart.
  ```
  → Galaxy S23 화면에 Flutter 기본 카운터 앱 표시 확인

- [ ] **Step 4: 초기 커밋**

  ```powershell
  cd D:\AI_Claude\pjt\health_uniapp
  git init
  git add .
  git commit -m "chore: Flutter 프로젝트 초기 설정 및 개발 환경 구성"
  ```

---

## 트러블슈팅

| 증상 | 해결 방법 |
|------|-----------|
| `flutter` 명령 인식 안 됨 | PowerShell 새 창 열기 (PATH 재로드) |
| `cmdline-tools component is missing` | Android Studio → SDK Manager → SDK Tools → "Command-line Tools" 설치 |
| `adb devices` 결과 없음 | USB 케이블 교체 (충전 전용 케이블 불가), MTP 모드 확인 |
| `adb devices` → `unauthorized` | `adb kill-server && adb start-server`, 폰 팝업 재확인 |
| `flutter run` → "No devices found" | `flutter devices` 로 기기 목록 확인 후 재연결 |
| Windows Defender가 flutter.bat 차단 | 설정 → Windows 보안 → 바이러스 제외 목록에 `C:\flutter` 추가 |

---

## 완료 기준

아래 명령이 모두 정상 동작하면 Phase 1 완료:

```powershell
flutter doctor     # [✓] Flutter, [✓] Android toolchain, [✓] VS Code
adb devices        # RFXXXXXXXX  device
flutter devices    # Galaxy S23 목록에 표시
flutter run        # 실기기에서 앱 실행 성공
```
