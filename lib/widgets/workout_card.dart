import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 운동 카드 — 종목 아이콘, 이름, 기기 출처, 상세 지표
class WorkoutCard extends StatelessWidget {
  final WorkoutSession workout;
  const WorkoutCard({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final isGalaxy    = workout.deviceName == 'Galaxy Watch';
    final deviceColor = isGalaxy ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);

    final dur = workout.duration;
    final durStr = dur.inHours > 0
        ? '${dur.inHours}h ${dur.inMinutes % 60}분'
        : '${dur.inMinutes}분';

    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: deviceColor.withValues(alpha: 0.12),
                  child: Icon(_icon(workout.exerciseType),
                      color: deviceColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(workout.name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                      Text(
                        '${workout.startTime.hour.toString().padLeft(2, '0')}:'
                        '${workout.startTime.minute.toString().padLeft(2, '0')}'
                        ' · $durStr',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 8, height: 8,
                  decoration:
                      BoxDecoration(color: deviceColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(workout.deviceName,
                    style: TextStyle(fontSize: 11, color: deviceColor)),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('거리',
                    workout.distanceKm > 0
                        ? '${workout.distanceKm.toStringAsFixed(1)}km'
                        : '—'),
                _stat('페이스', workout.paceString),
                _stat('심박',
                    workout.avgHeartRate > 0
                        ? workout.avgHeartRate.toStringAsFixed(0)
                        : '—'),
                _stat('칼로리',
                    workout.calories > 0
                        ? workout.calories.toStringAsFixed(0)
                        : '—'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _stat(String label, String value) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      );

  static IconData _icon(int type) {
    switch (type) {
      case 56:  return Icons.directions_run;
      case 79:  return Icons.directions_walk;
      case 8:   return Icons.directions_bike;
      case 74:  return Icons.pool;
      case 80:  return Icons.fitness_center;
      case 37:  return Icons.hiking;
      default:  return Icons.sports;
    }
  }
}
