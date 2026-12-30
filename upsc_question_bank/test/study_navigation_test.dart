import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/widgets/study_navigation.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Drawer uses real destinations at narrow width ($brightness)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      StudyDestination? selected;
      bool? requestedDark;
      final scaffoldKey = GlobalKey<ScaffoldState>();
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(
          key: scaffoldKey,
          drawer: StudyDrawer(
            email: 'student@example.com',
            premium: true,
            membershipLoading: false,
            dark: brightness == Brightness.dark,
            selectedTab: 0,
            onDestination: (d) => selected = d,
            onThemeChanged: (value) => requestedDark = value,
          ),
          body: const SizedBox.expand(),
        ),
      ));
      scaffoldKey.currentState!.openDrawer();
      await tester.pumpAndSettle();
      expect(find.text('MPSC PYQ Mantra'), findsOneWidget);
      expect(find.text('Premium member'), findsOneWidget);
      final drawerScroll = find.descendant(
        of: find.byType(StudyDrawer), matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(find.text('Study Material'), 100, scrollable: drawerScroll);
      await tester.tap(find.text('Study Material'));
      await tester.pumpAndSettle();
      expect(selected, StudyDestination.material);
      scaffoldKey.currentState!.openDrawer();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('My Subscription'), 150, scrollable: drawerScroll);
      await tester.tap(find.text('My Subscription'));
      await tester.pumpAndSettle();
      expect(selected, StudyDestination.subscription);
      scaffoldKey.currentState!.openDrawer();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('drawer-dark-mode')), 150,
        scrollable: drawerScroll);
      await tester.tap(find.byKey(const ValueKey('drawer-dark-mode')));
      await tester.pumpAndSettle();
      expect(requestedDark, brightness != Brightness.dark);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Bottom navigation offers Notes and Practice instead of placeholder tabs', (tester) async {
    var selected = -1;
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      bottomNavigationBar: StudyBottomNavigation(index: 0, onSelect: (i) => selected = i),
    )));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Downloads'), findsNothing);
    expect(find.text('Syllabus'), findsNothing);
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });
}
