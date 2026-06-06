import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:health_uniapp/main.dart';

void main() {
  setUpAll(() async {
    // 한국어 날짜 포맷 초기화 (HomeScreen에서 DateFormat('ko_KR') 사용)
    await initializeDateFormatting('ko_KR', null);
  });

  testWidgets('앱 시작 시 4탭 NavigationBar가 렌더링된다', (WidgetTester tester) async {
    await tester.pumpWidget(const HealthApp());
    await tester.pump(); // 첫 프레임 렌더링

    // 4개 탭 레이블 확인 (NavigationBar 내)
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('홈'), findsWidgets);
    expect(find.text('운동'), findsWidgets);
    expect(find.text('타임라인'), findsWidgets);
    expect(find.text('설정'), findsWidgets);
  });
}
