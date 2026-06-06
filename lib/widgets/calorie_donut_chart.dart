import 'dart:math';
import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

/// 홈 화면 칼로리 도넛 차트
/// - 24시간 원형 시계 위에 운동 세션을 호(arc)로 표시
/// - 12시 방향 = 자정(00:00), 시계 방향으로 시간 진행
/// - 파란색: Galaxy Watch 세션, 초록색: COROS 세션
/// - 중앙: 총 칼로리 (세션 탭 시 해당 세션 정보로 전환)
/// - 하단: 세션별 시간·칼로리 목록
class CalorieDonutChart extends StatefulWidget {
  final List<WorkoutSession> workouts;
  final double galaxyCalories; // Galaxy Watch TOTAL_CALORIES_BURNED 합산
  final double corosCalories;  // COROS 운동 세션별 칼로리 합산

  const CalorieDonutChart({
    super.key,
    required this.workouts,
    required this.galaxyCalories,
    required this.corosCalories,
  });

  @override
  State<CalorieDonutChart> createState() => _CalorieDonutChartState();
}

class _CalorieDonutChartState extends State<CalorieDonutChart> {
  int? _selectedIndex;

  static const double _chartSize = 200.0;
  static const double _ringRadius = 74.0;
  static const double _ringWidth = 22.0;

  @override
  Widget build(BuildContext context) {
    final selected = (_selectedIndex != null && _selectedIndex! < widget.workouts.length)
        ? widget.workouts[_selectedIndex!]
        : null;

    return Column(
      children: [
        // 도넛 차트 영역
        GestureDetector(
          onTapDown: (d) => _onTap(d.localPosition),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: _chartSize,
            height: _chartSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(_chartSize, _chartSize),
                  painter: _DonutPainter(
                    workouts: widget.workouts,
                    selectedIndex: _selectedIndex,
                    ringRadius: _ringRadius,
                    ringWidth: _ringWidth,
                  ),
                ),
                IgnorePointer(
                  child: _CenterInfo(
                    workout: selected,
                    galaxyCalories: widget.galaxyCalories,
                    corosCalories: widget.corosCalories,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        // 탭 힌트
        Text(
          widget.workouts.isEmpty ? '오늘 운동 기록 없음' : '세션 탭 → 상세',
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        // 세션 목록 — 시간·칼로리 표시
        if (widget.workouts.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 4),
          for (int i = 0; i < widget.workouts.length; i++)
            _SessionRow(
              workout: widget.workouts[i],
              isSelected: i == _selectedIndex,
              onTap: () => setState(
                () => _selectedIndex = (i == _selectedIndex) ? null : i,
              ),
            ),
        ],
      ],
    );
  }

  void _onTap(Offset localPos) {
    const center = Offset(_chartSize / 2, _chartSize / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);

    // 링 바깥이나 안쪽 탭 → 선택 해제
    if ((dist - _ringRadius).abs() > _ringWidth) {
      setState(() => _selectedIndex = null);
      return;
    }

    // 12시 방향 기준 시계 방향 각도 → 분(0~1440) 변환
    double angle = atan2(dy, dx) + pi / 2;
    if (angle < 0) angle += 2 * pi;
    final tapMin = (angle / (2 * pi)) * 1440;

    for (int i = 0; i < widget.workouts.length; i++) {
      final w = widget.workouts[i];
      final startMin = w.startTime.hour * 60.0 + w.startTime.minute;
      final endMin   = w.endTime.hour * 60.0 + w.endTime.minute;
      if (tapMin >= startMin && tapMin <= endMin) {
        setState(() => _selectedIndex = (i == _selectedIndex) ? null : i);
        return;
      }
    }
    setState(() => _selectedIndex = null);
  }
}

// 도넛 중앙 정보
// - 기본: Galaxy 소모칼로리 + COROS 세션 합산 → 총 kcal
// - 세션 탭 시: 해당 세션 이름·칼로리·시간 범위
class _CenterInfo extends StatelessWidget {
  final WorkoutSession? workout;
  final double galaxyCalories;
  final double corosCalories;

  const _CenterInfo({
    required this.workout,
    required this.galaxyCalories,
    required this.corosCalories,
  });

  @override
  Widget build(BuildContext context) {
    // 세션 선택 상태: 해당 세션 상세 표시
    if (workout case final w?) {
      final color = w.isGalaxyWatch ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(w.name,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center),
          const SizedBox(height: 2),
          Text(w.calories > 0 ? w.calories.toStringAsFixed(0) : '—',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(w.calories > 0 ? 'kcal' : '',
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(
            '${w.startTime.hour}:${w.startTime.minute.toString().padLeft(2, '0')}'
            '~${w.endTime.hour}:${w.endTime.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      );
    }

    // 기본 상태: Galaxy + COROS 분리 표시 → 합계
    final total = galaxyCalories + corosCalories;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Galaxy 소모칼로리
        _CalRow(
          color: const Color(0xFF378ADD),
          label: 'G',
          value: galaxyCalories,
        ),
        // COROS 세션 합산
        _CalRow(
          color: const Color(0xFF1D9E75),
          label: 'C',
          value: corosCalories,
        ),
        const SizedBox(height: 3),
        // 합계
        Text(
          total.toStringAsFixed(0),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const Text('kcal', style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

// 중앙 기기별 칼로리 한 줄 (● G 100)
class _CalRow extends StatelessWidget {
  final Color color;
  final String label;
  final double value;

  const _CalRow({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5, height: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3),
        Text(
          '$label ${value.toStringAsFixed(0)}',
          style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// 세션 행 — 도넛 아래 목록
class _SessionRow extends StatelessWidget {
  final WorkoutSession workout;
  final bool isSelected;
  final VoidCallback onTap;

  const _SessionRow({
    required this.workout,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        workout.isGalaxyWatch ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);
    String pad2(int n) => n.toString().padLeft(2, '0');
    final timeStr =
        '${workout.startTime.hour}:${pad2(workout.startTime.minute)}'
        ' ~ ${workout.endTime.hour}:${pad2(workout.endTime.minute)}';
    final dur = workout.duration;
    final durStr = dur.inHours > 0
        ? '${dur.inHours}h ${dur.inMinutes % 60}분'
        : '${dur.inMinutes}분';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            // 기기 색 점
            Container(
              width: 7, height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            // 운동명
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(workout.name,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w500)),
                  Text('$timeStr  ($durStr)',
                      style: const TextStyle(
                          fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
            // 칼로리
            Text(
              workout.calories > 0
                  ? '${workout.calories.toStringAsFixed(0)} kcal'
                  : '—',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: workout.calories > 0 ? color : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// CustomPainter — 24시간 도넛에 운동 세션 호 그리기
class _DonutPainter extends CustomPainter {
  final List<WorkoutSession> workouts;
  final int? selectedIndex;
  final double ringRadius;
  final double ringWidth;

  const _DonutPainter({
    required this.workouts,
    required this.selectedIndex,
    required this.ringRadius,
    required this.ringWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 배경 링 (회색 — 24시간 전체)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius),
      -pi / 2, // 12시 방향 시작
      2 * pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = Colors.grey.shade200,
    );

    // 운동 세션 호
    for (int i = 0; i < workouts.length; i++) {
      final w = workouts[i];
      final startMin = w.startTime.hour * 60.0 + w.startTime.minute;
      // 최소 호 크기 보장 (너무 짧은 세션도 보이도록)
      final durMin = w.duration.inMinutes.toDouble().clamp(3.0, 1440.0);

      final startAngle = -pi / 2 + (startMin / 1440) * 2 * pi;
      final sweepAngle = (durMin / 1440) * 2 * pi;

      final isSelected = i == selectedIndex;
      final color =
          w.isGalaxyWatch ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? ringWidth + 6 : ringWidth
          ..color = isSelected ? color : color.withValues(alpha: 0.80)
          ..strokeCap = StrokeCap.butt,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.selectedIndex != selectedIndex || !identical(old.workouts, workouts);
}
