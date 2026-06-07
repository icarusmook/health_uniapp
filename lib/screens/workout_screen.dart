import 'package:flutter/material.dart';
import '../services/health_service.dart';
import '../models/aggregated_data.dart';
import '../widgets/weekly_bar_chart.dart';
import '../widgets/workout_card.dart';
import '../widgets/calorie_donut_chart.dart';

class WorkoutScreen extends StatefulWidget {
  final HealthService service;
  const WorkoutScreen({super.key, required this.service});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  List<WorkoutSession> _todayWorkouts = [];
  Map<int, List<WorkoutSession>> _weekWorkouts = {};
  late TabController _tabController;
  int _filterIndex = 0; // 0=전체, 1=Galaxy, 2=COROS
  List<WorkoutSession> _filtered = []; // 필터 결과 캐시 (build마다 재생성 방지)
  int? _selectedWorkoutIndex; // 도넛 차트·카드 연동 선택 상태

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) {
          setState(() {
            _filterIndex = _tabController.index;
            _applyFilter(); // 탭 변경 시 필터 캐시 갱신
          });
        }
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    await widget.service.requestPermissions();
    final records = await widget.service.fetchTodayData();
    final summary = widget.service.aggregateToday(records);
    final week    = await widget.service.fetchWeekWorkouts();
    if (!mounted) return;
    setState(() {
      _todayWorkouts = summary.workouts;
      _weekWorkouts  = week;
      _loading       = false;
      _applyFilter(); // 데이터 로드 후 필터 캐시 갱신
    });
  }

  // 필터 인덱스에 따라 _filtered 캐시를 갱신 (build마다 List 재생성 방지)
  // 필터 변경 시 선택 상태도 초기화
  void _applyFilter() {
    _selectedWorkoutIndex = null;
    switch (_filterIndex) {
      case 1:
        _filtered = _todayWorkouts.where((w) => w.isGalaxyWatch).toList();
      case 2:
        _filtered = _todayWorkouts.where((w) => w.isCoros).toList();
      default:
        _filtered = List.of(_todayWorkouts);
    }
  }

  // 필터된 목록 기준 기기별 칼로리 합산 (도넛 차트 중앙 표시용)
  double get _galaxyCalories => _filtered
      .where((w) => w.isGalaxyWatch)
      .fold(0.0, (s, w) => s + w.calories);
  double get _corosCalories => _filtered
      .where((w) => w.isCoros)
      .fold(0.0, (s, w) => s + w.calories);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF378ADD),
        title: const Text('운동 기록',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: '전체'), Tab(text: 'Galaxy'), Tab(text: 'COROS')],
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
                          const Text('최근 7일 운동 시간',
                              style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 12),
                          WeeklyBarChart(weekData: _weekWorkouts),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _dot(const Color(0xFF378ADD), 'Galaxy Watch'),
                              const SizedBox(width: 16),
                              _dot(const Color(0xFF1D9E75), 'COROS'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 칼로리 도넛 차트 — 세션 카드와 연동
                  if (_filtered.isNotEmpty)
                    Card(
                      elevation: 0,
                      color: Theme.of(context).colorScheme.surface,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: CalorieDonutChart(
                          workouts: _filtered,
                          galaxyCalories: _galaxyCalories,
                          corosCalories: _corosCalories,
                          selectedIndex: _selectedWorkoutIndex,
                          onSessionSelected: (i) =>
                              setState(() => _selectedWorkoutIndex = i),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // 오늘 운동 헤더 — 건수 + 총 소모 칼로리
                  _WorkoutSummaryHeader(workouts: _filtered),
                  const SizedBox(height: 8),
                  if (_filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('운동 기록이 없습니다.',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    for (int i = 0; i < _filtered.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () => setState(() =>
                              _selectedWorkoutIndex =
                                  (i == _selectedWorkoutIndex) ? null : i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: i == _selectedWorkoutIndex
                                  ? Border.all(
                                      color: _filtered[i].isGalaxyWatch
                                          ? const Color(0xFF378ADD)
                                          : const Color(0xFF1D9E75),
                                      width: 2)
                                  : null,
                            ),
                            child: WorkoutCard(workout: _filtered[i]),
                          ),
                        ),
                      ),
                ],
              ),
            ),
    );
  }

}

// 오늘 운동 건수 + 총 소모 칼로리 요약 헤더
class _WorkoutSummaryHeader extends StatelessWidget {
  final List<WorkoutSession> workouts;
  const _WorkoutSummaryHeader({required this.workouts});

  @override
  Widget build(BuildContext context) {
    final totalCal = workouts.fold(0.0, (s, w) => s + w.calories);
    final totalMin = workouts.fold(0, (s, w) => s + w.duration.inMinutes);

    return Row(
      children: [
        Text('오늘 운동 (${workouts.length}건)',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const Spacer(),
        if (totalMin > 0) ...[
          const Icon(Icons.timer_outlined, size: 13, color: Colors.grey),
          const SizedBox(width: 2),
          Text('$totalMin분',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 10),
        ],
        if (totalCal > 0) ...[
          const Icon(Icons.local_fire_department_outlined,
              size: 13, color: Color(0xFFE87040)),
          const SizedBox(width: 2),
          Text('${totalCal.toStringAsFixed(0)} kcal',
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFE87040),
                  fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }
}

Widget _dot(Color color, String label) => Row(
      children: [
        Container(
            width: 8, height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
