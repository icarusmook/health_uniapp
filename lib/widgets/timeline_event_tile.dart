import 'package:flutter/material.dart';
import '../models/aggregated_data.dart';

// 타임라인 단일 이벤트 항목 — 시각 + 세로선 + 아이콘 + 라벨
class TimelineEventTile extends StatelessWidget {
  final TimelineEvent event;
  final bool isLast; // 마지막 항목이면 세로 연결선 숨김
  const TimelineEventTile({super.key, required this.event, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    // 기기에 따라 브랜드 색상 결정
    final isGalaxy    = event.device == 'Galaxy Watch';
    final deviceColor = isGalaxy ? const Color(0xFF378ADD) : const Color(0xFF1D9E75);
    // HH:MM 형식 시각 문자열
    final timeStr     =
        '${event.time.hour.toString().padLeft(2, '0')}:'
        '${event.time.minute.toString().padLeft(2, '0')}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 왼쪽: 시각 + 세로 연결선
        SizedBox(
          width: 48,
          child: Column(
            children: [
              Text(timeStr,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              if (!isLast)
                Container(
                    width: 2,
                    height: 44,
                    color: Colors.grey.shade200,
                    margin: const EdgeInsets.only(top: 4)),
            ],
          ),
        ),
        // 오른쪽: 이벤트 아이콘 + 제목/부제목
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                // 이벤트 종류별 아이콘 원형 배경
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _bgColor(),
                  child: Icon(_icon(), size: 16, color: _iconColor(deviceColor)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 이벤트 제목 — watchSwap은 주황색으로 강조
                      Text(event.label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: event.type == TimelineEventType.watchSwap
                                  ? Colors.orange
                                  : null)),
                      // 기기 정보 + 상세 데이터 부제목
                      Text(_subLabel(deviceColor),
                          style: TextStyle(fontSize: 11, color: deviceColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 이벤트 종류별 아이콘 배경 색상
  Color _bgColor() {
    switch (event.type) {
      case TimelineEventType.sleep:     return const Color(0xFFE8F0FF);
      case TimelineEventType.watchSwap: return const Color(0xFFFFF3E0);
      case TimelineEventType.workout:   return const Color(0xFFE8F4E8);
      case TimelineEventType.heartRate: return const Color(0xFFFCE4EC);
      case TimelineEventType.spo2:      return const Color(0xFFE3F2FD);
    }
  }

  // 아이콘 색상 — watchSwap은 주황색, 나머지는 기기 브랜드 색
  Color _iconColor(Color deviceColor) {
    if (event.type == TimelineEventType.watchSwap) return Colors.orange;
    return deviceColor;
  }

  // 이벤트 종류별 Material 아이콘
  IconData _icon() {
    switch (event.type) {
      case TimelineEventType.sleep:     return Icons.bedtime;
      case TimelineEventType.watchSwap: return Icons.watch;
      case TimelineEventType.workout:   return Icons.fitness_center;
      case TimelineEventType.heartRate: return Icons.favorite;
      case TimelineEventType.spo2:      return Icons.bloodtype;
    }
  }

  // 이벤트 종류별 부제목 문자열 생성
  String _subLabel(Color deviceColor) {
    switch (event.type) {
      case TimelineEventType.sleep:
        // 수면: 기기 + 총 수면 시간 (시:분 형식)
        final min = event.data['durationMin'] as int? ?? 0;
        return '● ${event.device} · ${min ~/ 60}h ${min % 60}m';
      case TimelineEventType.watchSwap:
        // 워치 교체: 이전 기기 → 새 기기
        return '${event.data['from']} → ${event.data['to']}';
      case TimelineEventType.workout:
        // 운동: 기기명만 표시
        return '● ${event.device}';
      case TimelineEventType.heartRate:
        // 심박수: 기기 + bpm 값
        return '● ${event.device} · ${event.data['bpm']} bpm';
      case TimelineEventType.spo2:
        // SpO2: 기기명만 표시
        return '● ${event.device}';
    }
  }
}
