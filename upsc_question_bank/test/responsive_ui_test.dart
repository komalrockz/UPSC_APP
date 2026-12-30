import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/core/design/app_scroll_behavior.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/home_screen.dart';
import 'package:upsc_question_bank/widgets/pinned_study_list.dart';
import 'package:upsc_question_bank/widgets/study_dropdown.dart';
import 'package:upsc_question_bank/widgets/study_app_bar.dart';
import 'package:upsc_question_bank/widgets/dashboard_tile.dart';

void main() {
  for (final spec in [
    (const Size(320, 568), 1.0),
    (const Size(360, 800), 1.0),
    (const Size(430, 932), 1.0),
    (const Size(768, 1024), 1.0),
    (const Size(844, 390), 1.0),
    (const Size(390, 844), 1.5),
  ]) {
    testWidgets('dashboard fits or scrolls at ${spec.$1} scale ${spec.$2}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = spec.$1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = PracticeSession('layout-test');
      addTearDown(session.dispose);
      await tester.pumpWidget(MaterialApp(
        scrollBehavior: const StudyScrollBehavior(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(spec.$2)),
          child: child!,
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('Dashboard')),
          body: HomeScreen(session: session),
          bottomNavigationBar: NavigationBar(
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Progress'),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Subscribe Now'),
        200,
        scrollable: find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Subscribe Now'), findsOneWidget);
    });
  }

  testWidgets('dashboard tiles do not stretch on a taller screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 740);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = PracticeSession('compact-layout-test');
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(
      scrollBehavior: const StudyScrollBehavior(),
      home: Scaffold(body: HomeScreen(session: session)),
    ));
    await tester.pumpAndSettle();
    final tile = find.byType(DashboardTile).first;
    final original = tester.getSize(tile);
    expect(original.height, lessThan(160));
    tester.view.physicalSize = const Size(390, 1000);
    await tester.pumpAndSettle();
    expect(tester.getSize(tile), original);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dropdown tolerates duplicate and stale options', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: SizedBox(width: 180, child: StudyDropdown(
        label: 'Subject', value: 'Removed subject',
        values: const ['History', 'History', 'Very long subject name that must wrap in the menu'],
        onChanged: (_) {},
      )),
    ))));
    expect(find.text('All'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('pinned header stays visible while rows scroll', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PinnedStudyList(
      header: const [Text('Pinned filter')],
      children: List.generate(50, (i) => ListTile(title: Text('Row $i'))),
    ))));
    final before = tester.getTopLeft(find.text('Pinned filter'));
    await tester.drag(find.byType(ListView), const Offset(0,-400));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Pinned filter')), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shortcut returns to root from a nested screen', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(
        builder: (context) => Scaffold(appBar: StudyAppBar(title: const Text('Detail')),
          body: const Text('Nested screen')),
      )), child: const Text('Open detail')),
    ))));
    await tester.tap(find.text('Open detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Open detail'), findsOneWidget);
  });
}
