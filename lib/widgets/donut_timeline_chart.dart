import 'dart:math';
import 'package:flutter/material.dart';
import 'package:health/health.dart';
import '../models/health_data.dart';
import '../models/aggregated_data.dart';

// 차트에 표시할 단일 활동 구간
class _Segment {
  final bool isSleep;   // true=수면, false=운동
  final DateTime start;
  final DateTime end;
  final Color color;
  final String label;   // 중앙 텍스트용 ("수면", "저녁 러닝", …)

  const _Segment({
    required this.isSleep,
    required this.start,
    required this.end,
    required this.color,
    required this.label,
  });

  Duration get duration => end.difference(start);
}

// 24시간 활동 분포 도넛 차트
// - 배경(회색) = 일상생활
// - 인디고 호    = 수면 (SLEEP_ASLEEP 레코드, 정확한 시간)
// - 기기 색 호   = 운동 (WORKOUT 레코드, Galaxy 파랑 / COROS 초록)
// - 12시 방향 = 자정(00:00), 시계 방향 진행
class DonutTimelineChart extends StatefulWidget {
  final List<HealthRecord> records;
  const DonutTimelineChart({super.key, required this.records});

  @override
  State<DonutTimelineChart> createState() => _DonutTimelineChartState();
}

class _DonutTimelineChartState extends State<DonutTimelineChart> {
  static const double _chartSize  = 200.0;
  static const double _ringRadius = 74.0;
  static const double _ringWidth  = 26.0;

  static const Color _sleepColor  = Color(0xFF3F51B5); // 인디고 — 수면
  static const Color _galaxyColor = Color(0xFF378ADD); // 파랑   — Galaxy Watch
  static const Color _corosColor  = Color(0xFF1D9E75); // 초록   — COROS

  int? _selectedIndex;
  late List<_Segment> _segments;
  late DateTime _todayBase; // 오늘 00:00 기준점 (각도 계산용)

  @override
  void initState() {
    super.initState();
    _buildSegments();
  }

  @override
  void didUpdateWidget(DonutTimelineChart old) {
    super.didUpdateWidget(old);
    if (!identical(old.records, widget.records)) _buildSegments();
  }

  // HealthRecord 목록 → _Segment 목록으로 변환
  // 오늘 범위(00:00~24:00) 밖으로 나가는 구간은 클리핑
  void _buildSegments() {
    final now    = DateTime.now();
    _todayBase   = DateTime(now.year, now.month, now.day);
    final dayEnd = _todayBase.add(const Duration(hours: 24));

    DateTime clip(DateTime dt) {
      if (dt.isBefore(_todayBase)) return _todayBase;
      if (dt.isAfter(dayEnd))      return dayEnd;
      return dt;
    }

    _segments = [];

    // 수면 구간 — SLEEP_ASLEEP 레코드 (인디고)
    for (final r in widget.records.where((r) => r.type == HealthDataType.SLEEP_ASLEEP)) {
      final s = clip(r.dateFrom);
      final e = clip(r.dateTo);
      if (e.isAfter(s)) {
        _segments.add(_Segment(
          isSleep: true,
          start: s,
          end:   e,
          color: _sleepColor,
          label: '수면',
        ));
      }
    }

    // 운동 구간 — WORKOUT 레코드 (기기 색)
    for (final r in widget.records.where((r) => r.type == HealthDataType.WORKOUT)) {
      final s = clip(r.dateFrom);
      final e = clip(r.dateTo);
      if (e.isAfter(s)) {
        final color = r.deviceName == 'Galaxy Watch' ? _galaxyColor : _corosColor;
        _segments.add(_Segment(
          isSleep: false,
          start: s,
          end:   e,
          color: color,
          label: buildExerciseName(r.dateFrom, r.value.toInt()),
        ));
      }
    }
  }

  // 탭 위치 → 해당 세그먼트 선택 (링 바깥 탭이면 해제)
  void _handleTap(Offset pos) {
    const half = _chartSize / 2;
    final dx = pos.dx - half;
    final dy = pos.dy - half;
    final dist = sqrt(dx * dx + dy * dy);

    // 링 반경에서 절반 두께 + 6px 여유 밖이면 선택 해제
    if ((dist - _ringRadius).abs() > _ringWidth / 2 + 6) {
      setState(() => _selectedIndex = null);
      return;
    }

    // atan2 결과(3시=0°) → 12시(자정) 기준 시계 방향 각도 → 분(0~1440)
    double angle = atan2(dy, dx) + pi / 2;
    if (angle < 0) angle += 2 * pi;
    final tapMin = (angle / (2 * pi)) * 1440;

    for (int i = 0; i < _segments.length; i++) {
      final s      = _segments[i];
      final startM = s.start.difference(_todayBase).inMinutes.toDouble();
      final endM   = s.end.difference(_todayBase).inMinutes.toDouble();
      if (tapMin >= startM && tapMin <= endM) {
        setState(() => _selectedIndex = i == _selectedIndex ? null : i);
        return;
      }
    }
    setState(() => _selectedIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    // 범례용 시간 집계
    Duration sleepTotal   = Duration.zero;
    Duration galaxyTotal  = Duration.zero;
    Duration corosTotal   = Duration.zero;
    for (final s in _segments) {
      if (s.isSleep) {
        sleepTotal += s.duration;
      } else if (s.color == _galaxyColor) {
        galaxyTotal += s.duration;
      } else {
        corosTotal += s.duration;
      }
    }
    final workoutTotal = galaxyTotal + corosTotal;
    final occupied     = sleepTotal + workoutTotal;
    // 일상생활 = 오늘 자정부터 현재까지의 경과 시간 − 수면 − 운동
    // (24시간 기준이 아닌 현재 시각 기준으로 계산해야 실시간으로 정확함)
    final elapsed  = DateTime.now().difference(_todayBase);
    final dailyTotal = elapsed > occupied ? elapsed - occupied : Duration.zero;

    final selected = (_selectedIndex != null && _selectedIndex! < _segments.length)
        ? _segments[_selectedIndex!]
        : null;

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
        // 차트 본체 — 좌우에 18시/6시 레이블 배치
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 32,
              child: Text('18시', style: labelStyle, textAlign: TextAlign.center),
            ),
            GestureDetector(
              onTapDown: (d) => _handleTap(d.localPosition),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: _chartSize,
                height: _chartSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(_chartSize, _chartSize),
                      painter: _ActivityPainter(
                        segments:      _segments,
                        selectedIndex: _selectedIndex,
                        todayBase:     _todayBase,
                        ringRadius:    _ringRadius,
                        ringWidth:     _ringWidth,
                      ),
                    ),
                    IgnorePointer(
                      child: _CenterInfo(selected: selected),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(
              width: 32,
              child: Text('6시', style: labelStyle, textAlign: TextAlign.center),
            ),
          ],
        ),
        const SizedBox(height: 2),
        // 하단 레이블: 12시 (정오, 6시 방향)
        const Text('12시', style: labelStyle),
        const SizedBox(height: 14),
        // 범례 — 2행 × 2열 (수면·일상생활 / Galaxy운동·COROS운동)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendItem(color: _sleepColor,         label: '수면',       dur: sleepTotal),
            const SizedBox(width: 20),
            _LegendItem(color: Colors.grey.shade300, label: '일상생활',  dur: dailyTotal),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendItem(color: _galaxyColor, label: 'Galaxy 운동', dur: galaxyTotal),
            const SizedBox(width: 20),
            _LegendItem(color: _corosColor,  label: 'COROS 운동',  dur: corosTotal),
          ],
        ),
      ],
    );
  }
}

// 도넛 중앙 정보 위젯
// - 기본 상태: "오늘 / 활동 분포"
// - 세그먼트 선택 시: 레이블 + 시간 범위 + 지속 시간
class _CenterInfo extends StatelessWidget {
  final _Segment? selected;
  const _CenterInfo({required this.selected});

  static String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final hStr = h > 0 ? '$h시간' : '';
    final mStr = m > 0 ? '$m분' : '';
    if (hStr.isEmpty) return mStr.isEmpty ? '0분' : mStr;
    return mStr.isEmpty ? hStr : '$hStr $mStr';
  }

  @override
  Widget build(BuildContext context) {
    if (selected case final s?) {
      final timeStr =
          '${s.start.hour}:${s.start.minute.toString().padLeft(2, '0')}'
          ' ~ ${s.end.hour}:${s.end.minute.toString().padLeft(2, '0')}';
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.label,
            style: TextStyle(
                fontSize: 11, color: s.color, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(timeStr,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(_fmt(s.duration),
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      );
    }
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('오늘',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        Text('활동 분포',
            style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

// 범례 아이템 — 색 점 + 레이블 + 시간
class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final Duration dur;
  const _LegendItem(
      {required this.color, required this.label, required this.dur});

  @override
  Widget build(BuildContext context) {
    final h = dur.inHours;
    final m = dur.inMinutes % 60;
    final timeStr = h == 0
        ? '${m}m'
        : (m == 0 ? '${h}h' : '${h}h ${m}m');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label  $timeStr',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }
}

// CustomPainter — 회색 배경 링 위에 수면·운동 구간 호 그리기
class _ActivityPainter extends CustomPainter {
  final List<_Segment> segments;
  final int? selectedIndex;
  final DateTime todayBase;
  final double ringRadius;
  final double ringWidth;

  const _ActivityPainter({
    required this.segments,
    required this.selectedIndex,
    required this.todayBase,
    required this.ringRadius,
    required this.ringWidth,
  });

  // DateTime → 캔버스 라디안 각도 (00:00 = -π/2, 시계 방향)
  double _toAngle(DateTime dt) {
    final minutes = dt.difference(todayBase).inMinutes.toDouble();
    return -pi / 2 + (minutes / 1440) * 2 * pi;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 배경 링 (회색 — 일상생활 구간)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius),
      -pi / 2,
      2 * pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = Colors.grey.shade200,
    );

    // 수면 → 운동 순서로 그리기 (운동이 수면 위에 표시)
    // 탭 선택된 세그먼트는 마지막에 그려 다른 것 위로 오게 함
    final drawOrder = List.generate(segments.length, (i) => i)
      ..sort((a, b) {
        if (a == selectedIndex) return 1;
        if (b == selectedIndex) return -1;
        // 수면 먼저 (0), 운동 나중 (1)
        return (segments[a].isSleep ? 0 : 1)
            .compareTo(segments[b].isSleep ? 0 : 1);
      });

    for (final i in drawOrder) {
      final s = segments[i];
      var startAngle = _toAngle(s.start);
      var sweepAngle = _toAngle(s.end) - startAngle;
      if (sweepAngle <= 0) sweepAngle += 2 * pi;

      // 5분 미만 세션도 보이도록 최소 호 크기 보장
      const minSweep = 5 / 1440 * 2 * pi;
      if (sweepAngle < minSweep) sweepAngle = minSweep;

      final isSelected   = i == selectedIndex;
      final strokeWidth  = isSelected ? ringWidth + 8 : ringWidth;
      final alpha        = isSelected ? 1.0 : 0.88;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = s.color.withValues(alpha: alpha)
          ..strokeCap = StrokeCap.butt,
      );
    }

    // 현재 시각 인디케이터 — 링 바깥에 빨간 삼각형으로 표시
    _drawCurrentTimeIndicator(canvas, center);
  }

  // 현재 시각(DateTime.now()) 위치에 링 바깥 삼각형 그리기
  // tip이 링을 가리키고 base가 바깥쪽을 향하는 형태
  void _drawCurrentTimeIndicator(Canvas canvas, Offset center) {
    final elapsedMin = DateTime.now().difference(todayBase).inMinutes.toDouble();
    if (elapsedMin < 0 || elapsedMin > 1440) return;

    final angle = -pi / 2 + (elapsedMin / 1440) * 2 * pi;

    // 링 외부 엣지(ringRadius + ringWidth/2)에서 살짝 떨어진 위치에 삼각형 배치
    final tipR  = ringRadius + ringWidth / 2 + 3.0; // 링 바깥 3px
    final baseR = tipR + 9.0;                        // 삼각형 높이 9px
    const halfW = 4.5;                               // 밑변 반폭 (px)

    final tipX  = center.dx + tipR  * cos(angle);
    final tipY  = center.dy + tipR  * sin(angle);
    final baseX = center.dx + baseR * cos(angle);
    final baseY = center.dy + baseR * sin(angle);

    // 반경 방향의 수직(±90°)으로 밑변 두 꼭짓점 계산
    final p1x = baseX + halfW * cos(angle + pi / 2);
    final p1y = baseY + halfW * sin(angle + pi / 2);
    final p2x = baseX + halfW * cos(angle - pi / 2);
    final p2y = baseY + halfW * sin(angle - pi / 2);

    final path = Path()
      ..moveTo(tipX, tipY)
      ..lineTo(p1x, p1y)
      ..lineTo(p2x, p2y)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE53935) // 빨강
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_ActivityPainter old) =>
      old.selectedIndex != selectedIndex || !identical(old.segments, segments);
}
