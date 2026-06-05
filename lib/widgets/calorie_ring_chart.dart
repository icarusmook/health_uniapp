import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

// 칼로리 도넛 링 차트 — Galaxy(파란) + COROS(초록) + 잔여량(회색)
class CalorieRingChart extends StatelessWidget {
  final double galaxyCalories;
  final double corosCalories;
  final double goalCalories;

  const CalorieRingChart({
    super.key,
    required this.galaxyCalories,
    required this.corosCalories,
    this.goalCalories = 500,
  });

  @override
  Widget build(BuildContext context) {
    final total     = galaxyCalories + corosCalories;
    final remaining = (goalCalories - total).clamp(0.0, goalCalories);

    final sections = <PieChartSectionData>[
      if (galaxyCalories > 0)
        PieChartSectionData(
          value: galaxyCalories,
          color: const Color(0xFF378ADD),
          radius: 22,
          showTitle: false,
        ),
      if (corosCalories > 0)
        PieChartSectionData(
          value: corosCalories,
          color: const Color(0xFF1D9E75),
          radius: 22,
          showTitle: false,
        ),
      PieChartSectionData(
        // 칼로리가 0이면 전체를 회색으로 채워 빈 차트 방지
        value: remaining > 0 ? remaining : (total == 0 ? goalCalories : 0),
        color: Colors.grey.shade200,
        radius: 22,
        showTitle: false,
      ),
    ];

    return SizedBox(
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: 270, // 12시 방향 시작
              sectionsSpace: 2,
              centerSpaceRadius: 55,
              sections: sections,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${total.toInt()}',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('kcal',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
