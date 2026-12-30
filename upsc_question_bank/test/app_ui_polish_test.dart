import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/screens/auth_screen.dart';
import 'package:upsc_question_bank/theme/app_theme.dart';
import 'package:upsc_question_bank/widgets/pinned_study_list.dart';
import 'package:upsc_question_bank/widgets/study_score_panel.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Shared score panel at narrow width and enlarged text ($brightness)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: Scaffold(body: ListView(children: const [
          StudyScorePanel(
            label: 'Practice score', value: '11 / 52',
            detail: '21% · No negative marking', fraction: 11 / 52,
            metrics: [
              (label: 'Correct', value: '11', color: null),
              (label: 'Incorrect', value: '20', color: null),
              (label: 'Unanswered', value: '21', color: null),
            ],
          ),
        ])),
      ));
      expect(find.text('11 / 52'), findsOneWidget);
      expect(find.text('Unanswered'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Auth design retains register and local validation', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: darkAppTheme, home: const AuthScreen()));
    expect(find.text('MPSC PYQ Mantra'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email and at least 8 password characters.'), findsOneWidget);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Study lists constrain width on tablet without hiding navigation', (tester) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PinnedStudyList(
      header: const [Text('Title')],
      children: const [ListTile(title: Text('Topic'))],
      footer: const [Text('Footer')],
    ))));
    expect(tester.getSize(find.byType(ListView)).width, lessThanOrEqualTo(760));
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
