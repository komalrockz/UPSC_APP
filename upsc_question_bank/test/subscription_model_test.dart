import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/subscription.dart';

Map<String, dynamic> data(String? expiry) => {
  'server_time': '2026-12-30T12:00:00Z',
  'active_until': expiry,
  'last_expiry': null,
  'plans': [
    {'id': 'plan', 'name': 'Monthly', 'description': 'Testing',
      'duration_days': 30, 'price_paise': 9900},
  ],
  'manual_history': [],
};

void main() {
  test('membership is based on server time, not local device clock', () {
    expect(SubscriptionSnapshot.fromJson(data('2026-12-30T12:00:01Z')).premium, isTrue);
    expect(SubscriptionSnapshot.fromJson(data('2026-12-30T12:00:00Z')).premium, isFalse);
    expect(SubscriptionSnapshot.fromJson(data(null)).premium, isFalse);
  });
  test('plan price is display-only and uses paise', () {
    final plan = SubscriptionSnapshot.fromJson(data(null)).plans.single;
    expect(plan.indicativePrice, '₹99');
    expect(plan.durationDays, 30);
    expect(const SubscriptionPlan('id', 'Test', '', 30, 9950).indicativePrice, '₹99.50');
  });
  test('revocation history parses without inventing an expiry', () {
    final row = data(null);
    row['manual_history'] = [
      {'plan_name':'Monthly','granted_at':'2026-12-29T12:00:00Z',
        'revoked_at':'2026-12-30T12:00:00Z','expires_at':null},
    ];
    final grant = SubscriptionSnapshot.fromJson(row).manualHistory.single;
    expect(grant.revokedAt, isNotNull);
    expect(grant.expiresAt, isNull);
  });
}
