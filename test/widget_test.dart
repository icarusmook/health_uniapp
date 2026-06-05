import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_uniapp/main.dart';

void main() {
  testWidgets('앱 시작 시 4탭 NavigationBar가 렌더링된다', (WidgetTester tester) async {
    await tester.pumpWidget(const HealthApp());
    await tester.pump();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('홈'), findsWidgets);
    expect(find.text('운동'), findsWidgets);
    expect(find.text('타임라인'), findsWidgets);
    expect(find.text('설정'), findsWidgets);
  });
}
