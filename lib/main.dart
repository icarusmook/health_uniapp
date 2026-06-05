import 'package:flutter/material.dart';
import 'package:health/health.dart' show HealthConnectSdkStatus;
import 'package:url_launcher/url_launcher.dart';
import 'services/health_service.dart';
import 'models/health_data.dart';

// 앱 진입점
void main() {
  runApp(const HealthApp());
}

// 루트 앱 위젯 — Galaxy Watch 색상(#378ADD)을 시드로 머티리얼 테마 생성
class HealthApp extends StatelessWidget {
  const HealthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Health Unify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF378ADD)),
      ),
      home: const HealthCheckScreen(),
    );
  }
}

/// Phase 2 확인용 화면 — Health Connect 연결 및 데이터 읽기 결과 표시
class HealthCheckScreen extends StatefulWidget {
  const HealthCheckScreen({super.key});

  @override
  State<HealthCheckScreen> createState() => _HealthCheckScreenState();
}

class _HealthCheckScreenState extends State<HealthCheckScreen> {
  // HealthService 인스턴스: Health Connect 연동 전담 서비스
  final _service = HealthService();

  // 화면에 표시할 상태 메시지
  String _status = '초기화 중...';

  // 수신된 건강 데이터 레코드 수
  int _recordCount = 0;

  @override
  void initState() {
    super.initState();
    // 위젯 생성 즉시 초기화 시작
    _initialize();
  }

  /// Health Connect 상태 확인 → 권한 요청 → 데이터 읽기 순서로 진행
  Future<void> _initialize() async {
    // Health Connect 상태 확인
    // Galaxy S23 (Android 14+)은 시스템 내장이므로 sdkAvailable 반환
    // health 12.2.1 기준 enum 값:
    //   sdkUnavailable(1)                       — 기기 미지원 또는 Android 너무 구형
    //   sdkUnavailableProviderUpdateRequired(2) — Health Connect 업데이트 필요
    //   sdkAvailable(3)                         — 정상 사용 가능
    final hcStatus = await _service.getHealthConnectStatus();
    if (hcStatus == HealthConnectSdkStatus.sdkUnavailable) {
      // 기기가 Health Connect를 지원하지 않거나 Android 버전이 너무 낮은 경우
      // Android 14+의 Galaxy S23은 시스템 내장이므로 이 분기에 진입하지 않음
      setState(() => _status = '이 기기는 Health Connect를 지원하지 않습니다.\n(Android 8.0 이상 + Health Connect 설치 필요)');
      return;
    }
    if (hcStatus == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) {
      // 구형 Android에서 Health Connect 업데이트가 필요한 경우
      if (!mounted) return;
      _showInstallDialog();
      return;
    }

    setState(() => _status = '권한 요청 중...');

    // 권한 요청 — 사용자가 허용/거부 선택
    final granted = await _service.requestPermissions();
    if (!granted) {
      setState(() => _status = '권한이 거부되었습니다.\n설정에서 Health Connect 권한을 허용해 주세요.');
      return;
    }

    setState(() => _status = '데이터 읽는 중...');

    // 오늘 데이터 읽기 — 모든 허용된 데이터 타입 조회
    final List<HealthRecord> records = await _service.fetchTodayData();

    // 콘솔에 상세 출력 (VS Code 디버그 콘솔에서 확인)
    debugPrint('=== Health Connect 데이터 (${records.length}건) ===');
    for (final r in records) {
      debugPrint(r.toString());
    }
    debugPrint('=== 출력 완료 ===');

    setState(() {
      _recordCount = records.length;
      _status = '데이터 로드 완료';
    });
  }

  // 구형 Android 기기에서 Health Connect 미설치 시에만 호출됨
  // Galaxy S23 (Android 14+)은 시스템 내장이므로 이 다이얼로그가 뜨지 않음
  void _showInstallDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Health Connect 필요'),
        content: const Text('이 앱은 Android Health Connect가 필요합니다.\nPlay Store에서 설치해 주세요.'),
        actions: [
          TextButton(
            onPressed: () { if (context.mounted) Navigator.pop(context); },
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              // Play Store에서 Health Connect 앱 설치 페이지로 이동
              await launchUrl(
                Uri.parse(
                  'https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata',
                ),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('설치하기'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Unify — Phase 2 확인'),
        // Galaxy Watch 색상(#378ADD) 적용
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 로드 완료 시: 체크 아이콘 + 건수 표시
            if (_status == '데이터 로드 완료') ...[
              // COROS 색상(#1D9E75)으로 성공 아이콘 표시
              const Icon(Icons.check_circle, color: Color(0xFF1D9E75), size: 64),
              const SizedBox(height: 16),
              Text('$_recordCount건 수신 완료',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text('VS Code 디버그 콘솔에서 상세 내용 확인',
                  style: TextStyle(color: Colors.grey)),
            ] else ...[
              // 진행 중: 스피너 + 상태 메시지 표시
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(_status, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
