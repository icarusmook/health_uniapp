import 'dart:math';
import 'package:flutter/material.dart';
import 'package:health/health.dart';
import '../models/health_data.dart';

// 시간당 기기 활성·운동 여부 (사전 계산)
class _HourSlot {
  final bool galaxy;
  final bool coros;
  final bool workout;
  const _HourSlot({required this.galaxy, required this.coros, required this.workout});
}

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
  // 차트 크기 상수 — 탭 핸들러와 SizedBox가 공유
  static const double _chartSize = 200.0;

  int? _selectedHour;
  late List<_HourSlot> _hourSlots;

  @override
  void initState() {
    super.initState();
    _buildSlots();
  }

  @override
  void didUpdateWidget(DonutTimelineChart old) {
    super.didUpdateWidget(old);
    // 레코드 리스트가 교체됐을 때만 재계산
    if (!identical(old.records, widget.records)) _buildSlots();
  }

  // 오늘 날짜를 기준으로 24개 시간 슬롯 사전 계산
  // (레코드별 날짜 기준이 아닌 오늘 기준 — 자정 넘김 레코드도 정확히 처리)
  void _buildSlots() {
    final today = DateTime.now();
    final base  = DateTime(today.year, today.month, today.day);
    _hourSlots = List.generate(24, (h) {
      final hStart = base.add(Duration(hours: h));
      final hEnd   = hStart.add(const Duration(hours: 1));
      bool galaxy = false, coros = false, workout = false;
      for (final r in widget.records) {
        if (r.dateFrom.isBefore(hEnd) && r.dateTo.isAfter(hStart)) {
          if (r.deviceName == 'Galaxy Watch') { galaxy = true; }
          else if (r.deviceName == 'COROS') { coros = true; }
          if (r.type == HealthDataType.WORKOUT) { workout = true; }
        }
      }
      return _HourSlot(galaxy: galaxy, coros: coros, workout: workout);
    });
  }

  // 선택된 시간대의 착용 기기 이름 반환 (사전 계산 슬롯 활용)
  String _hourSummary(int h) {
    if (_hourSlots[h].galaxy) return 'Galaxy Watch';
    if (_hourSlots[h].coros) return 'COROS';
    return '미착용';
  }

  // 탭 위치를 시간대(0~23)로 변환 — 자정=12시 방향 기준
  void _handleTap(Offset pos) {
    const size = _chartSize;
    final center = Offset(size / 2, size / 2);
    final dx   = pos.dx - center.dx;
    final dy   = pos.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);

    // 도넛 링 영역 밖 탭 시 선택 해제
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
    // Galaxy Watch / COROS 활성 시간 집계 (사전 계산 슬롯 활용)
    int galaxyH = 0, corosH = 0;
    for (final slot in _hourSlots) {
      if (slot.galaxy) { galaxyH++; }
      else if (slot.coros) { corosH++; }
    }

    // 시계 문자판 스타일 4방향 레이블 텍스트 스타일
    const labelStyle = TextStyle(
      fontSize: 10,
      color: Colors.grey,
      fontWeight: FontWeight.w500,
    );

    return Column(
      children: [
        // 상단 레이블: 0시 (자정, 12시 방향)
        const Text('0시', style: labelStyle),
        const SizedBox(height: 2),
        // 차트 좌우에 6시/18시 레이블 — Row crossAxisAlignment.center로 수직 중앙 정렬
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 좌측 레이블: 18시 (9시 방향)
            const SizedBox(width: 32, child: Text('18시', style: labelStyle, textAlign: TextAlign.center)),
            GestureDetector(
              onTapDown: (d) => _handleTap(d.localPosition),
              child: SizedBox(
                width: _chartSize,
                height: _chartSize,
                child: CustomPaint(
                  painter: _DonutPainter(
                    hourSlots: _hourSlots,
                    selectedHour: _selectedHour,
                  ),
                  // 도넛 중앙 텍스트: 선택 시 해당 시간, 미선택 시 "오늘"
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
            // 우측 레이블: 6시 (3시 방향)
            const SizedBox(width: 32, child: Text('6시', style: labelStyle, textAlign: TextAlign.center)),
          ],
        ),
        const SizedBox(height: 2),
        // 하단 레이블: 12시 (정오, 6시 방향)
        const Text('12시', style: labelStyle),
        const SizedBox(height: 12),
        // 기기별 시간 요약 — "Xh (X%) ● Galaxy Watch"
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

  // 기기별 하단 요약 위젯 (색상, 이름, 시간수)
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

// CustomPainter — 내부 기기 링 + 외부 운동 링 그리기
class _DonutPainter extends CustomPainter {
  final List<_HourSlot> hourSlots;
  final int? selectedHour;

  // List는 컴파일 타임 상수가 아니므로 const 생략
  _DonutPainter({
    required this.hourSlots,
    required this.selectedHour,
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
      final sweepAngle = 13.5 * pi / 180; // 15° 중 1.5° 간격 (세그먼트 사이 공백)

      // 사전 계산된 슬롯에서 기기·운동 여부 조회
      final hasGalaxy  = hourSlots[h].galaxy;
      final hasCoros   = hourSlots[h].coros;
      final hasWorkout = hourSlots[h].workout;

      // 기기에 따라 내부 링 색상 결정
      Color innerColor;
      if (hasGalaxy) {
        innerColor = const Color(0xFF378ADD); // 파란색: Galaxy Watch
      } else if (hasCoros) {
        innerColor = const Color(0xFF1D9E75); // 초록색: COROS
      } else {
        innerColor = Colors.grey.shade200;    // 회색: 미착용
      }
      // 선택된 시간대는 반투명 처리
      if (selectedHour == h) {
        innerColor = innerColor.withValues(alpha: 0.55);
      }

      // 기기 링(내부) 그리기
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

      // 운동 링(외부) 그리기 — 운동 있는 시간대만 주황색으로 표시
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
      old.selectedHour != selectedHour || !identical(old.hourSlots, hourSlots);
}
