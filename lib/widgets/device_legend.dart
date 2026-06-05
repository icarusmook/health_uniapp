import 'package:flutter/material.dart';

// 출처 범례 — 파란점(Galaxy Watch) + 초록점(COROS) 가로 배치
class DeviceLegend extends StatelessWidget {
  const DeviceLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(const Color(0xFF378ADD)),
        const SizedBox(width: 4),
        const Text('Galaxy Watch', style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(width: 16),
        _dot(const Color(0xFF1D9E75)),
        const SizedBox(width: 4),
        const Text('COROS', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
