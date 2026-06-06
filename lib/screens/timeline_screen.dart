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
  List<TimelineEvent> _events = [];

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
    if (!mounted) return;
    setState(() {
      _records = records;
      _events  = events;
      _loading = false;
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
                  // 타임라인 이벤트 목록
                  Card(
                    elevation: 0,
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('시간순 활동',
                              style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 12),
                          if (_events.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('활동 기록이 없습니다.',
                                    style: TextStyle(color: Colors.grey)),
                              ),
                            )
                          else
                            ...[
                              for (int i = 0; i < _events.length; i++)
                                TimelineEventTile(
                                  event: _events[i],
                                  isLast: i == _events.length - 1,
                                ),
                            ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 24시간 도넛 차트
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
                          const Text('세그먼트 탭 → 시간대 상세',
                              style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
