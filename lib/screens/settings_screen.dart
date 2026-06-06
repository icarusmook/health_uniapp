import 'package:flutter/material.dart';
import '../services/health_service.dart';

class SettingsScreen extends StatefulWidget {
  final HealthService service;
  const SettingsScreen({super.key, required this.service});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, Set<String>>? _debugInfo;
  bool _loadingDebug = false;

  Future<void> _loadDebugInfo() async {
    setState(() => _loadingDebug = true);
    final info = await widget.service.fetchDebugSourceApps();
    if (!mounted) return;
    setState(() {
      _debugInfo = info;
      _loadingDebug = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('설정',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF378ADD),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 데이터 소스 확인 카드
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.manage_search, color: Color(0xFF378ADD)),
                  title: const Text('데이터 소스 확인',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                    'Health Connect에서 읽은 앱 패키지명 조회',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: _loadingDebug
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : TextButton(
                          onPressed: _loadDebugInfo,
                          child: const Text('조회'),
                        ),
                ),
                // 디버그 정보 표시
                if (_debugInfo != null) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final entry in _debugInfo!.entries) ...[
                          Row(
                            children: [
                              Container(
                                width: 6, height: 6,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF378ADD),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Text(entry.key,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey)),
                              ),
                            ],
                          ),
                          for (final app in entry.value)
                            Padding(
                              padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
                              child: Row(
                                children: [
                                  // 기기 판별 결과 색상 표시
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: HealthService.isGalaxyDevice(app)
                                          ? const Color(0xFF378ADD).withValues(alpha: 0.15)
                                          : HealthService.isCorosDevice(app)
                                              ? const Color(0xFF1D9E75).withValues(alpha: 0.15)
                                              : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      HealthService.isGalaxyDevice(app)
                                          ? 'Galaxy'
                                          : HealthService.isCorosDevice(app)
                                              ? 'COROS'
                                              : '미식별',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: HealthService.isGalaxyDevice(app)
                                            ? const Color(0xFF378ADD)
                                            : HealthService.isCorosDevice(app)
                                                ? const Color(0xFF1D9E75)
                                                : Colors.grey,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(app,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontFamily: 'monospace'),
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
