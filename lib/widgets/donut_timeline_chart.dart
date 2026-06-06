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

  // 해당 시간대(h)에 특정 기기(device)의 레코드가 있는지 확인
  // deviceName은 HealthRecord의 getter (sourceApp 기반)
  bool _deviceInHour(int h, String device) {
    return widget.records.any((r) {
      if (r.deviceName != device) return false;
      final base      = DateTime(r.dateFrom.year, r.dateFrom.month, r.dateFrom.day);
      final hourStart = base.add(Duration(hours: h));
      final hourEnd   = hourStart.add(const Duration(hours: 1));
      return r.dateFrom.isBefore(hourEnd) && r.dateTo.isAfter(hourStart);
    });
  }

  // 선택된 시간대의 착용 기기 이름 반환
  String _hourSummary(int h) {
    if (_deviceInHour(h, 'Galaxy Watch')) return 'Galaxy Watch';
    if (_deviceInHour(h, 'COROS')) return 'COROS';
    return '미착용';
  }

  // 탭 위치를 시간대(0~23)로 변환 — 자정=12시 방향 기준
  void _handleTap(Offset pos) {
    const size = 200.0;
    final center = const Offset(size / 2, size / 2);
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
    // Galaxy Watch / COROS 활성 시간 집계
    int galaxyH = 0, corosH = 0;
    for (int h = 0; h < 24; h++) {
      if (_deviceInHour(h, 'Galaxy Watch')) {
        galaxyH++;
      } else if (_deviceInHour(h, 'COROS')) {
        corosH++;
      }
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
        const SizedBox(height: 12),
        // 하단 기기별 시간 요약 — "Xh (X%) ● Galaxy Watch"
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
  final List<HealthRecord> records;
  final int? selectedHour;
  final bool Function(int h, String device) deviceInHour;

  const _DonutPainter({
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
      final sweepAngle = 13.5 * pi / 180; // 15° 중 1.5° 간격 (세그먼트 사이 공백)

      final hasGalaxy  = deviceInHour(h, 'Galaxy Watch');
      final hasCoros   = deviceInHour(h, 'COROS');
      // 해당 시간대에 WORKOUT 타입 레코드가 있으면 운동 링 표시
      final hasWorkout = records.any((r) {
        if (r.type != HealthDataType.WORKOUT) return false;
        final base   = DateTime(r.dateFrom.year, r.dateFrom.month, r.dateFrom.day);
        final hStart = base.add(Duration(hours: h));
        final hEnd   = hStart.add(const Duration(hours: 1));
        return r.dateFrom.isBefore(hEnd) && r.dateTo.isAfter(hStart);
      });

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
      old.selectedHour != selectedHour || old.records.length != records.length;
}
