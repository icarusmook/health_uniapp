import 'package:flutter/material.dart';

// 기기별 분리 지표 카드 — Galaxy/COROS 각각의 수치 + 합계를 한 카드에 표시
class SplitMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String totalValue;   // 합계 수치 (크게 표시)
  final String unit;
  final String galaxyValue;  // Galaxy Watch 수치
  final String corosValue;   // COROS 수치

  const SplitMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.totalValue,
    required this.unit,
    required this.galaxyValue,
    required this.corosValue,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            // 왼쪽: 아이콘 + 합계 수치
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 6),
                      Text(label,
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(totalValue,
                          style: const TextStyle(
                              fontSize: 28, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 3),
                      Text(unit,
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            // 오른쪽: Galaxy / COROS 분리 수치
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _DeviceRow(
                    color: const Color(0xFF378ADD),
                    name: 'Galaxy',
                    value: galaxyValue,
                  ),
                  const SizedBox(height: 6),
                  _DeviceRow(
                    color: const Color(0xFF1D9E75),
                    name: 'COROS',
                    value: corosValue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  final Color color;
  final String name;
  final String value;
  const _DeviceRow({required this.color, required this.name, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(name, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(width: 6),
        Text(value,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}
