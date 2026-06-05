# Phase 3 UI 화면 구현 설계

**날짜:** 2026-06-06  
**범위:** Flutter 3개 화면 + 하단 4탭 내비게이션  
**데이터:** 실제 Health Connect 데이터 (Phase 2의 `HealthService` 재사용)

---

## 1. 전체 구조

### 내비게이션
- 하단 4탭: **홈 / 운동 / 타임라인 / 설정**
- 설정 탭: 빈 화면 (Phase 4에서 구현)
- 활성 탭 색상: `#378ADD` (Galaxy Watch 파란색)

### 앱 컬러
| 항목 | 값 |
|------|----|
| Galaxy Watch | `#378ADD` |
| COROS PACE 3 | `#1D9E75` |
| 운동 하이라이트 | `#FF6D00` |
| 배경 | `#F8F9FA` |

### 파일 구조
```
lib/
  main.dart                  ← 앱 진입점, MaterialApp + 4탭 Scaffold
  screens/
    home_screen.dart          ← 홈 화면
    workout_screen.dart       ← 운동 기록 화면
    timeline_screen.dart      ← 타임라인 화면
    settings_screen.dart      ← 설정 화면 (빈 화면)
  widgets/
    device_legend.dart        ← 출처 범례 (파란점/초록점)
    calorie_ring_chart.dart   ← 칼로리 도넛 차트 (fl_chart)
    metric_card.dart          ← 지표 카드 (걸음수/심박 등)
    sleep_card.dart           ← 수면 카드
    weekly_bar_chart.dart     ← 주간 운동 막대 그래프 (fl_chart)
    workout_card.dart         ← 운동 카드
    timeline_event_tile.dart  ← 타임라인 이벤트 항목
    donut_timeline_chart.dart ← 24시간 도넛 차트 (CustomPaint)
  services/
    health_service.dart       ← 기존 유지 (checkPermissions 추가됨)
  models/
    health_data.dart          ← 기존 유지
```

---

## 2. 홈 화면 (`home_screen.dart`)

### 레이아웃 (위→아래 스크롤)
1. **헤더**: 오늘 날짜 + 알림 아이콘 (파란 AppBar)
2. **출처 범례**: 파란점 Galaxy Watch / 초록점 COROS
3. **칼로리 링 차트**: Galaxy + COROS 합산 도넛형, fl_chart `PieChart`
4. **4개 지표 그리드** (2×2):
   - 걸음수 (Galaxy ●) / 운동거리 (COROS ●)
   - 평균심박 (Galaxy ●) / 페이스 (COROS ●)
5. **수면 카드**: 총 수면 / 깊은잠 / REM (Galaxy Watch 전용)
6. **건강 지표 그리드** (1×2): SpO2 (Galaxy ●) / VO2Max (COROS ●)

### 기기 우선순위 원칙
- Galaxy Watch와 COROS가 동일 시간대에 같은 데이터 타입을 모두 기록한 경우 → **Galaxy Watch 우선**
- 한 기기만 연결된 시간대는 해당 기기 데이터를 그대로 사용
- 판별 기준: `HealthRecord.sourceApp` 내 'samsung' 포함 → Galaxy, 'coros' 포함 → COROS
- 시간대는 하드코딩하지 않음 — 실제 Health Connect에 기록된 데이터 기준

```dart
// 우선순위 적용 예시 (동일 타입·동일 시간 구간 중복 시)
List<HealthRecord> dedup(List<HealthRecord> records) {
  // 같은 타입·겹치는 시간대에 두 기기 데이터가 모두 있으면 Galaxy 우선 선택
  // 중복 없으면 그대로 유지
}
```

### 데이터 매핑
```dart
// HealthService.fetchTodayData() 결과에서 집계 (우선순위 적용 후)
// ── 양쪽 집계 (연결된 기기 데이터 모두 합산) ──────────────────
steps       → STEPS 합계           (중복 구간은 Galaxy 우선)
distance    → WORKOUT 거리 합계     (양쪽 운동 세션 전체)
calories    → ACTIVE_ENERGY_BURNED 합계  (중복 구간은 Galaxy 우선)
heartRate   → HEART_RATE 전체 평균  (중복 구간은 Galaxy 우선)
workouts    → WORKOUT 세션 전체     (양쪽 기기 운동 기록 모두 표시, 출처 명시)

// ── Galaxy Watch 전용 ────────────────────────────────────────
sleep       → SLEEP_ASLEEP + SLEEP_DEEP + SLEEP_REM
spo2        → BLOOD_OXYGEN 최근값

// ── COROS 전용 ──────────────────────────────────────────────
pace        → WORKOUT 평균 페이스   (COROS 러닝 세션 기준)
vo2max      → VO2MAX 최근값         (health 12.2.1 미지원 시 "-" 표시)
```

---

## 3. 운동 기록 화면 (`workout_screen.dart`)

### 레이아웃
1. **탭 필터**: 전체 / Galaxy / COROS (`TabBar`)
2. **주간 막대 그래프**: 월~일 × 기기별 누적 막대, fl_chart `BarChart`
   - Galaxy: 파란색 / COROS: 초록색 / 같은 날 있으면 쌓기(stacked)
3. **오늘 운동 목록**: `ListView` of `WorkoutCard`
   - 종목 아이콘 (Material Icons)
   - 운동명: `buildExerciseName(startTime, exerciseType)` (CLAUDE.md 규칙)
   - 출처 기기 점(●) 표시
   - 시작 시각, 운동 시간
   - 하단 상세: 거리 / 페이스 / 평균심박 / 칼로리

### 운동명 자동 생성 (CLAUDE.md 기준)
```dart
String getTimePeriod(int hour) { ... }   // 새벽/아침/오전/점심/오후/저녁/밤/심야
String getExerciseName(int type) { ... } // 56:러닝, 79:산책, 8:자전거 등
String buildExerciseName(DateTime start, int type) =>
    '${getTimePeriod(start.hour)} ${getExerciseName(type)}';
```

---

## 4. 타임라인 화면 (`timeline_screen.dart`)

### 레이아웃
1. **시간순 통합 리스트** (`ListView`):
   - 수면 이벤트 (😴 Galaxy)
   - 워치 교체 이벤트 (⌚ 14:00 Galaxy→COROS) — 주황색 강조
   - 운동 이벤트 (🏃/🚶 종목 아이콘)
   - 심박/SpO2 측정값
2. **24시간 도넛 차트** (`CustomPaint`, 2중 링):
   - **내부 링** (두꺼운): 기기 활성 시간 — 파란(Galaxy) / 초록(COROS) / 회색(미착용)
   - **외부 링** (얇은, 주황 `#FF6D00`): 운동으로 기록된 시간대만 강조
   - 자정(00:00) = 12시 방향 기준
   - 세그먼트 탭 → 해당 시간대 상세 표시
3. **요약**: Galaxy Xh (X%) / COROS Xh (X%)

### 워치 교체 이벤트 감지
```dart
// HealthRecord.sourceApp에 'samsung' 포함 → Galaxy, 'coros' 포함 → COROS
// 시간순 정렬 후 인접한 두 레코드의 기기가 다를 때 교체 이벤트 삽입
// CLAUDE.md 기기 사용 패턴: 14:00 전후로 교체 예상
// 교체 이벤트는 타임라인에서 주황색(#FF6D00)으로 강조 표시
```

---

## 5. 설정 화면 (`settings_screen.dart`)
- 빈 화면: "설정 화면 (준비 중)" 텍스트
- Phase 4에서 구현

---

## 6. 상태 관리
- 각 화면은 `StatefulWidget`으로 독립 상태 관리
- `HealthService`는 싱글톤 — 화면 간 공유
- 데이터 로딩: 각 화면 `initState` → `addPostFrameCallback` → fetch
- 로딩 중: `CircularProgressIndicator`
- 오류/빈 데이터: 안내 메시지

---

## 7. 패키지
- `fl_chart`: 칼로리 도넛 차트, 주간 막대 그래프
- `health`: 기존 Health Connect 연동
- `intl`: 날짜 한국어 포맷 (`DateFormat('yyyy년 M월 d일 EEEE', 'ko')`)
- `CustomPaint`: 24시간 도넛 차트 (fl_chart로 자정 기준 회전 어렵기 때문)
