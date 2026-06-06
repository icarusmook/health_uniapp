import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/aggregated_data.dart';

// 최근 7일 운동 시간 누적 막대 그래프 — Galaxy(파란)/COROS(초록) 색 구분
class WeeklyBarChart extends StatelessWidget {
  // key: 0=6일 전 ~ 6=오늘
  final Map<int, List<WorkoutSession>> weekData;
  const WeeklyBarChart({super.key, required this.weekData});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // M/d 형식 날짜 레이블 (0=6일전 ~ 6=오늘)
    final labels = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      return '${d.month}/${d.day}';
    });

    final groups = List.generate(7, (i) {
      final sessions = weekData[i] ?? [];
      final gMin = sessions
          .where((w) => w.deviceName == 'Galaxy Watch')
          .fold(0.0, (s, w) => s + w.duration.inMinutes.clamp(0, 1440).toDouble());
      final cMin = sessions
          .where((w) => w.deviceName == 'COROS')
          .fold(0.0, (s, w) => s + w.duration.inMinutes.clamp(0, 1440).toDouble());

      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: gMin + cMin,
            rodStackItems: [
              BarChartRodStackItem(0,    gMin,        const Color(0xFF378ADD)),
              BarChartRodStackItem(gMin, gMin + cMin, const Color(0xFF1D9E75)),
            ],
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    return SizedBox(
      height: 110,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final isToday = v.toInt() == 6; // 6=오늘
                  return Text(
                    labels[v.toInt()],
                    style: TextStyle(
                      fontSize: 11,
                      color: isToday ? const Color(0xFF378ADD) : Colors.grey,
                      fontWeight:
                          isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                },
              ),
            ),
            leftTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}
