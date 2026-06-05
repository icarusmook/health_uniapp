import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 수면 카드 — 총 수면, 깊은잠, REM (Galaxy Watch 전용)
class SleepCard extends StatelessWidget {
  final SleepSummary? sleep;
  const SleepCard({super.key, required this.sleep});

  @override
  Widget build(BuildContext context) {
    if (sleep == null) {
      return Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.bedtime_outlined, color: Color(0xFF378ADD)),
              SizedBox(width: 8),
              Text('수면 데이터 없음', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    // Duration을 "Xh Ym" 형식으로 포맷
    String fmt(Duration d) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return m > 0 ? '${h}h ${m}m' : '${h}h';
    }

    final s = sleep!;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bedtime, color: Color(0xFF378ADD), size: 18),
                const SizedBox(width: 6),
                const Text('수면',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const Spacer(),
                Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(
                      color: Color(0xFF378ADD), shape: BoxShape.circle),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('총 수면', fmt(s.total), Colors.indigo),
                _stat('깊은잠', fmt(s.deep), Colors.blue),
                _stat('REM', fmt(s.rem), Colors.teal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      );
}
