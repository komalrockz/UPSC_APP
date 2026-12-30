class SubscriptionPlan {
  final String id, name, description;
  final int durationDays, pricePaise;
  const SubscriptionPlan(this.id, this.name, this.description, this.durationDays,
      this.pricePaise);

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) =>
      SubscriptionPlan(json['id'] as String, json['name'] as String,
          json['description'] as String, json['duration_days'] as int,
          json['price_paise'] as int);

  String get indicativePrice =>
      '₹${(pricePaise / 100).toStringAsFixed(pricePaise % 100 == 0 ? 0 : 2)}';
}

class SubscriptionGrant {
  final String planName;
  final DateTime grantedAt;
  final DateTime? expiresAt, revokedAt;
  const SubscriptionGrant(this.planName, this.grantedAt, this.expiresAt, this.revokedAt);
  factory SubscriptionGrant.fromJson(Map<String, dynamic> row) =>
      SubscriptionGrant(row['plan_name'] as String,
          DateTime.parse(row['granted_at'] as String),
          _date(row['expires_at']), _date(row['revoked_at']));
}

DateTime? _date(dynamic value) => value == null ? null : DateTime.parse(value as String);

class SubscriptionSnapshot {
  final DateTime serverTime;
  final DateTime? activeUntil, lastExpiry;
  final List<SubscriptionPlan> plans;
  final List<SubscriptionGrant> manualHistory;
  const SubscriptionSnapshot(this.serverTime, this.activeUntil, this.lastExpiry,
      this.plans, this.manualHistory);
  factory SubscriptionSnapshot.fromJson(Map<String, dynamic> row) =>
      SubscriptionSnapshot(
        DateTime.parse(row['server_time'] as String),
        _date(row['active_until']), _date(row['last_expiry']),
        List.unmodifiable((row['plans'] as List).map((p) =>
            SubscriptionPlan.fromJson(Map<String, dynamic>.from(p as Map)))),
        List.unmodifiable((row['manual_history'] as List).map((g) =>
            SubscriptionGrant.fromJson(Map<String, dynamic>.from(g as Map)))),
      );
  bool get premium => activeUntil?.isAfter(serverTime) ?? false;
}
