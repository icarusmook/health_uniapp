import 'package:flutter/material.dart';
import '../services/health_service.dart';
import '../models/health_data.dart';
import '../models/aggregated_data.dart';
import '../widgets/donut_timeline_chart.dart';
import '../widgets/timeline_event_tile.dart';

class TimelineScreen extends StatefulWidget {
  final HealthService service;
  const TimelineScreen({super.key, required this.service});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  bool _loading = true;
  List<HealthRecord> _records = [];
  List<TimelineEvent> _activityEvents = [];   // 운동·수면·워치교체 이벤트
  List<TimelineEvent> _measurementEvents = []; // 심박·SpO2 측정 이벤트

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    await widget.service.requestPermissions();
    final records = await widget.service.fetchTodayData();
    final events  = widget.service.buildTimeline(records);

    // 운동 관련: 수면·운동·워치교체 / 측정: 심박·SpO2
    const activityTypes = {
      TimelineEventType.sleep,
      TimelineEventType.workout,
      TimelineEventType.watchSwap,
    };
    const measureTypes = {
      TimelineEventType.heartRate,
      TimelineEventType.spo2,
    };

    if (!mounted) return;
    setState(() {
      _records           = records;
      _activityEvents    = events.where((e) => activityTypes.contains(e.type)).toList();
      _measurementEvents = events.where((e) => measureTypes.contains(e.type)).toList();
      _loading           = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: const Text('하루 타임라인',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 24시간 활동 분포 도넛 차트 — 수면·운동·일상생활
                  Card(
                    elevation: 0,
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('24시간 활동 분포',
                              style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 16),
                          DonutTimelineChart(records: _records),
                          const SizedBox(height: 8),
                          const Text('구간 탭 → 상세 정보',
                              style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 운동 기록 섹션 — 수면·운동 세션·워치교체
                  _TimelineCard(
                    title: '운동 기록',
                    events: _activityEvents,
                    emptyText: '운동 기록이 없습니다.',
                  ),
                  const SizedBox(height: 12),

                  // 측정 데이터 섹션 — 심박수·SpO2
                  _TimelineCard(
                    title: '측정 데이터',
                    events: _measurementEvents,
                    emptyText: '측정 데이터가 없습니다.',
                  ),
                ],
              ),
            ),
    );
  }
}

// 섹션 카드 — 헤더 탭으로 접기/펼치기 가능
class _TimelineCard extends StatefulWidget {
  final String title;
  final List<TimelineEvent> events;
  final String emptyText;

  const _TimelineCard({
    required this.title,
    required this.events,
    required this.emptyText,
  });

  @override
  State<_TimelineCard> createState() => _TimelineCardState();
}

class _TimelineCardState extends State<_TimelineCard> {
  bool _expanded = true; // 기본: 펼침

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // 헤더 — 탭으로 접기/펼치기
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Text(widget.title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  const SizedBox(width: 8),
                  // 건수 배지
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${widget.events.length}건',
                        style: const TextStyle(
                            fontSize: 10, color: Colors.grey)),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          // 이벤트 목록 (펼침 상태에서만 표시)
          if (_expanded) ...[
            const Divider(height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: widget.events.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(widget.emptyText,
                            style: const TextStyle(color: Colors.grey)),
                      ),
                    )
                  : Column(
                      children: [
                        for (int i = 0; i < widget.events.length; i++)
                          TimelineEventTile(
                            event: widget.events[i],
                            isLast: i == widget.events.length - 1,
                          ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
