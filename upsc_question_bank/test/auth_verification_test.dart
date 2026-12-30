import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsc_question_bank/core/design/theme_preference.dart';
import 'package:upsc_question_bank/screens/auth_screen.dart';
import 'package:upsc_question_bank/services/auth_flow_service.dart';

class _FakeAuth implements AuthFlowService {
  String? registered, signedIn, verifiedEmail, verifiedCode;
  @override
  Future<void> signIn(String email, String password) async {
    signedIn = email;
  }
  @override
  Future<void> register(String email, String password) async {
    registered = email;
  }
  @override
  Future<void> resendRegistrationCode(String email) async {}
  @override
  Future<void> verifyEmailCode(String email, String token) async {
    verifiedEmail = email;
    verifiedCode = token;
  }
}

Future<void> tapVisible(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Registration requires confirmation and a six digit code', (tester) async {
    final fake = _FakeAuth();
    await tester.pumpWidget(MaterialApp(home: AuthScreen(service: fake)));
    await tapVisible(tester, 'Create an account');
    await tester.enterText(find.byKey(const ValueKey('auth-email')), 'student@example.com');
    await tester.enterText(find.byKey(const ValueKey('auth-password')), 'Password123!');
    await tester.enterText(find.byKey(const ValueKey('auth-confirm')), 'Password123!');
    await tapVisible(tester, 'Register');
    expect(fake.registered, 'student@example.com');
    expect(find.text('Verify your email'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('auth-code')), '123');
    await tapVisible(tester, 'Verify email');
    expect(fake.verifiedCode, isNull);
    expect(find.text('Enter the six-digit verification code.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('auth-code')), '123456');
    await tapVisible(tester, 'Verify email');
    expect(fake.verifiedEmail, 'student@example.com');
    expect(fake.verifiedCode, '123456');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Sign-in offers only password login and registration', (tester) async {
    final fake = _FakeAuth();
    await tester.pumpWidget(MaterialApp(home: AuthScreen(service: fake)));
    expect(find.text('Sign in with email code'), findsNothing);
    expect(find.text('Create an account'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('auth-email')), 'student@example.com');
    await tester.enterText(find.byKey(const ValueKey('auth-password')), 'Password123!');
    await tapVisible(tester, 'Sign in');
    expect(fake.signedIn, 'student@example.com');
    expect(fake.registered, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('Theme preference persists latest value', () async {
    SharedPreferences.setMockInitialValues({'dark_theme': true});
    final prefs = await SharedPreferences.getInstance();
    final preference = ThemePreference(prefs);
    expect(preference.value, isTrue);
    preference.select(false);
    expect(preference.value, isFalse);
    preference.select(true);
    preference.select(false);
    await preference.saved;
    expect(prefs.getBool('dark_theme'), isFalse);
    preference.dispose();
    final restored = ThemePreference(prefs);
    expect(restored.value, isFalse);
    restored.dispose();
  });
}
