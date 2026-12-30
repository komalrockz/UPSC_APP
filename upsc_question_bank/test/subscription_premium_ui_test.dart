import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/subscription.dart';
import 'package:upsc_question_bank/screens/subscription_screen.dart';

const plans = [
  SubscriptionPlan('monthly', 'Monthly Plan', 'Premium access', 30, 9900),
  SubscriptionPlan('quarterly', 'Quarterly Plan', 'Premium access', 90, 24900),
  SubscriptionPlan('yearly', 'Yearly Plan', 'Premium access', 365, 79900),
];

SubscriptionSnapshot sample({bool premium = false, bool empty = false}) {
  final now = DateTime.utc(2026, 12, 30);
  return SubscriptionSnapshot(
    now,
    premium ? now.add(const Duration(days: 30)) : null,
    null,
    empty ? const <SubscriptionPlan>[] : plans,
    const <SubscriptionGrant>[],
  );
}

Future<void> showView(WidgetTester tester, SubscriptionSnapshot data,
    {Size size = const Size(390, 844), double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(body: SafeArea(child: SubscriptionMembershipView(
      snapshot: data, onRefresh: () async {},
    ))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('free student can select a configured plan and review it without a payment',
      (tester) async {
    await showView(tester, sample());
    expect(find.text('Unlock Premium'), findsOneWidget);
    expect(find.text('Monthly Plan · ₹99 / 30 days'), findsOneWidget);
    final quarter = find.byKey(const ValueKey('subscription-plan-quarterly'));
    await tester.scrollUntilVisible(quarter, 200);
    await tester.tap(quarter);
    await tester.pumpAndSettle();
    expect(find.text('Quarterly Plan · ₹249 / 90 days'), findsOneWidget);
    await tester.tap(find.text('Review selected plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan details'), findsOneWidget);
    expect(find.text('90 days · Indicative total price'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active premium student has membership management but no plan offers',
      (tester) async {
    await showView(tester, sample(premium: true));
    expect(find.text('Premium membership'), findsOneWidget);
    expect(find.textContaining('Valid until'), findsOneWidget);
    expect(find.text('Choose your plan'), findsNothing);
    expect(find.text('Review selected plan'), findsNothing);
    await tester.scrollUntilVisible(find.text('Refresh membership'), 200);
    expect(find.byKey(const ValueKey('subscription-plan-monthly')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no plans available does not show a review action', (tester) async {
    await showView(tester, sample(empty: true));
    await tester.scrollUntilVisible(find.text('No plans are currently available.'), 150);
    expect(find.text('Review selected plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small phone with larger text can scroll and review plans', (tester) async {
    await showView(tester, sample(), size: const Size(320, 568), textScale: 1.5);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('subscription-plan-yearly')), 150);
    await tester.tap(find.byKey(const ValueKey('subscription-plan-yearly')));
    await tester.pumpAndSettle();
    expect(find.text('Yearly Plan · ₹799 / 365 days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lowest daily cost badge follows actual data, not plan name', (tester) async {
    await showView(tester, sample());
    final yearly = find.byKey(const ValueKey('subscription-plan-yearly'));
    await tester.scrollUntilVisible(yearly, 200);
    expect(find.descendant(of: yearly, matching: find.text('Lowest price per day')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
