import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/home_screen.dart';
import 'package:upsc_question_bank/widgets/dashboard_tile.dart';

void main() {
  testWidgets('MPSC PYQ Mantra dashboard smoke test', (
    WidgetTester tester,
  ) async {
    final session = PracticeSession('smoke-test');
    addTearDown(session.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeScreen(session: session)),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(DashboardTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
