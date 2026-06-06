import 'package:flutter/material.dart';
import 'package:health/health.dart';
import 'package:intl/intl.dart';
import '../services/health_service.dart';
import '../models/aggregated_data.dart';
import '../widgets/device_legend.dart';
import '../widgets/metric_card.dart';
import '../widgets/split_metric_card.dart';
import '../widgets/calorie_donut_chart.dart';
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
  double _galaxyCalories = 0;
  double _corosCalories = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    await widget.service.requestPermissions(); // Health Connect 권한 요청
    final records = await widget.service.fetchTodayData();
    final summary = widget.service.aggregateToday(records);

    final deduped = widget.service.deduplicateByPriority(records);

    // Galaxy: TOTAL_CALORIES_BURNED 합산 (삼성헬스가 갤럭시워치 수집분 기록)
    // 없으면 ACTIVE_ENERGY_BURNED로 폴백
    var gCal = deduped
        .where((r) =>
            r.type == HealthDataType.TOTAL_CALORIES_BURNED &&
            HealthService.isGalaxyDevice(r.deviceName))
        .fold(0.0, (s, r) => s + r.value);
    if (gCal == 0) {
      gCal = deduped
          .where((r) =>
              r.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
              HealthService.isGalaxyDevice(r.deviceName))
          .fold(0.0, (s, r) => s + r.value);
    }

    // COROS: 운동 세션별 내장 칼로리 합산 (WorkoutHealthValue.totalEnergyBurned)
    // TOTAL_CALORIES_BURNED를 별도로 쓰지 않는 COROS의 칼로리 소스
    final cCal = deduped
        .where((r) =>
            r.type == HealthDataType.WORKOUT &&
            HealthService.isCorosDevice(r.deviceName))
        .fold(0.0, (s, r) => s + r.workoutCalories);

    if (!mounted) return;
    setState(() {
      _summary = summary;
      // 기기 분리도 실패하면 전체 칼로리를 Galaxy 색으로 fallback
      _galaxyCalories = (gCal + cCal > 0) ? gCal : summary.calories;
      _corosCalories  = (gCal + cCal > 0) ? cCal : 0;
      _loading = false;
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

                  // 칼로리 도넛 차트 — 24시간 시계 위 운동 세션 호 표시
                  Card(
                    elevation: 0,
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: CalorieDonutChart(
                        workouts: _summary.workouts,
                        galaxyCalories: _galaxyCalories,
                        corosCalories: _corosCalories,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 걸음수 — Galaxy/COROS 분리 + 합계
                  SplitMetricCard(
                    icon: Icons.directions_walk,
                    label: '걸음수',
                    totalValue: _summary.steps.toString(),
                    unit: 'steps',
                    galaxyValue: _summary.galaxySteps.toString(),
                    corosValue: _summary.corosSteps.toString(),
                  ),
                  const SizedBox(height: 8),

                  // 운동거리 — Galaxy/COROS 분리 + 합계
                  SplitMetricCard(
                    icon: Icons.route,
                    label: '운동거리',
                    totalValue: _summary.distanceKm.toStringAsFixed(1),
                    unit: 'km',
                    galaxyValue: '${_summary.galaxyDistanceKm.toStringAsFixed(1)} km',
                    corosValue: '${_summary.corosDistanceKm.toStringAsFixed(1)} km',
                  ),
                  const SizedBox(height: 8),

                  // 평균심박 + 페이스 2열 그리드
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          icon: Icons.favorite,
                          label: '평균심박',
                          value: _summary.avgHeartRate > 0
                              ? _summary.avgHeartRate.toStringAsFixed(0)
                              : '—',
                          unit: 'bpm',
                          deviceColor: const Color(0xFF378ADD),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricCard(
                          icon: Icons.speed,
                          label: '페이스',
                          value: _summary.avgPace,
                          unit: '/km',
                          deviceColor: const Color(0xFF1D9E75),
                        ),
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
