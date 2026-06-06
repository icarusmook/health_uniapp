import 'package:flutter/material.dart';
import 'package:health/health.dart';
import 'package:intl/intl.dart';
import '../services/health_service.dart';
import '../models/aggregated_data.dart';
import '../models/health_data.dart';
import '../widgets/device_legend.dart';
import '../widgets/metric_card.dart';
import '../widgets/calorie_ring_chart.dart';
import '../widgets/sleep_card.dart';

class HomeScreen extends StatefulWidget {
  final HealthService service;
  const HomeScreen({super.key, required this.service});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  TodaySummary _summary = const TodaySummary();
  List<HealthRecord> _records = [];
  double _galaxyCalories = 0;
  double _corosCalories = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final records = await widget.service.fetchTodayData();
    final summary = widget.service.aggregateToday(records);

    // 칼로리 값 1회만 계산 (dedup 이중 계산 제거)
    final deduped = widget.service.deduplicateByPriority(records);
    final gCal = deduped
        .where((r) =>
            r.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
            r.deviceName == 'Galaxy Watch')
        .fold(0.0, (s, r) => s + r.value);
    final cCal = deduped
        .where((r) =>
            r.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
            r.deviceName == 'COROS')
        .fold(0.0, (s, r) => s + r.value);

    if (!mounted) return;
    setState(() {
      _records  = records;
      _summary  = summary;
      _galaxyCalories = gCal;
      _corosCalories = cCal;
      _loading  = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('yyyy년 M월 d일 EEEE', 'ko').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Health Unify',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            Text(dateStr,
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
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
                  const DeviceLegend(),
                  const SizedBox(height: 16),

                  // 칼로리 도넛 링 차트 — Galaxy + COROS 합산
                  Center(
                    child: CalorieRingChart(
                      galaxyCalories: _galaxyCalories,
                      corosCalories: _corosCalories,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4개 핵심 지표 그리드 — 걸음수/거리/심박/페이스
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.4,
                    children: [
                      MetricCard(
                        icon: Icons.directions_walk,
                        label: '걸음수',
                        value: _summary.steps.toString(),
                        unit: 'steps',
                        deviceColor: const Color(0xFF378ADD),
                      ),
                      MetricCard(
                        icon: Icons.route,
                        label: '운동거리',
                        value: _summary.distanceKm.toStringAsFixed(1),
                        unit: 'km',
                        deviceColor: const Color(0xFF1D9E75),
                      ),
                      MetricCard(
                        icon: Icons.favorite,
                        label: '평균심박',
                        value: _summary.avgHeartRate > 0
                            ? _summary.avgHeartRate.toStringAsFixed(0)
                            : '—',
                        unit: 'bpm',
                        deviceColor: const Color(0xFF378ADD),
                      ),
                      MetricCard(
                        icon: Icons.speed,
                        label: '페이스',
                        value: _summary.avgPace,
                        unit: '/km',
                        deviceColor: const Color(0xFF1D9E75),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 수면 카드 — Galaxy Watch 전용
                  SleepCard(sleep: _summary.sleep),
                  const SizedBox(height: 8),

                  // 건강 지표 그리드 — SpO2(Galaxy) / VO2Max(COROS)
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          icon: Icons.bloodtype,
                          label: 'SpO2',
                          value: _summary.spo2 > 0
                              ? '${_summary.spo2.toStringAsFixed(0)}%'
                              : '—',
                          unit: '혈중산소',
                          deviceColor: const Color(0xFF378ADD),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: MetricCard(
                          icon: Icons.air,
                          label: 'VO2Max',
                          value: '—',
                          unit: 'ml/kg/min',
                          deviceColor: Color(0xFF1D9E75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

}
