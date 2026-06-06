import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/aggregated_data.dart';

// 이번 주 운동 시간 누적 막대 그래프 — Galaxy(파란)/COROS(초록) 색 구분
class WeeklyBarChart extends StatelessWidget {
  // key: weekday 1=월 ~ 7=일
  final Map<int, List<WorkoutSession>> weekData;
  const WeeklyBarChart({super.key, required this.weekData});

  @override
  Widget build(BuildContext context) {
    const labels = ['월', '화', '수', '목', '금', '토', '일'];
    final today = DateTime.now().weekday; // 1=월 ~ 7=일

    final groups = List.generate(7, (i) {
      final sessions = weekData[i + 1] ?? [];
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
                  final isToday = v.toInt() + 1 == today;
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
