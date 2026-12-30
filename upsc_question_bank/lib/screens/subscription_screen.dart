import 'package:flutter/material.dart';

import '../models/subscription.dart';
import '../services/supabase_service.dart';
import '../widgets/study_app_bar.dart';

class SubscriptionScreen extends StatefulWidget {
  final String userId;
  final Future<void> Function()? refreshContent;
  const SubscriptionScreen({
    super.key, required this.userId, this.refreshContent,
  });

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  SubscriptionSnapshot? snapshot;
  bool loading = false;
  String? error;

  bool get valid => mounted &&
      SupabaseService.client.auth.currentUser?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    if (loading || !valid) return;
    setState(() { loading = true; error = null; snapshot = null; });
    try {
      final result = await SupabaseService.client.rpc('subscription_student_v43');
      if (!valid) return;
      final data = SubscriptionSnapshot.fromJson(Map<String, dynamic>.from(result as Map));
      if (widget.refreshContent != null) await widget.refreshContent!();
      if (valid) setState(() => snapshot = data);
    } catch (_) {
      if (valid) setState(() => error = 'Unable to verify membership. Please refresh or contact the administrator.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: StudyAppBar(
        title: const Text('My Subscription'),
        actions: [
          IconButton(
            tooltip: 'Refresh membership',
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: data != null
            ? SubscriptionMembershipView(snapshot: data, onRefresh: load)
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading) ...[
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        const Text('Checking membership…'),
                      ] else ...[
                        Icon(Icons.cloud_off_outlined, size: 40,
                            color: colors.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(
                          error ?? 'Unable to verify membership.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: load, child: const Text('Retry')),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

const _gold = Color(0xFFFFD581);
const _cream = Color(0xFFFFF5DF);
const _heroInk = Color(0xFF14172F);

String _membershipDate(BuildContext context, DateTime date) {
  final local = date.toLocal();
  final material = MaterialLocalizations.of(context);
  return '${material.formatMediumDate(local)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

/// A presentation-only view. A selected plan is never a purchase or entitlement.
class SubscriptionMembershipView extends StatefulWidget {
  final SubscriptionSnapshot snapshot;
  final Future<void> Function() onRefresh;
  const SubscriptionMembershipView({
    super.key,
    required this.snapshot,
    required this.onRefresh,
  });

  @override
  State<SubscriptionMembershipView> createState() => _SubscriptionMembershipViewState();
}

class _SubscriptionMembershipViewState extends State<SubscriptionMembershipView> {
  String? _selectedId;

  SubscriptionPlan? get _selectedPlan {
    final plans = widget.snapshot.plans;
    if (plans.isEmpty || widget.snapshot.premium) return null;
    for (final plan in plans) {
      if (plan.id == _selectedId) return plan;
    }
    return plans.first;
  }

  String? get _lowestDailyCostId {
    final plans = widget.snapshot.plans;
    if (plans.length < 2 ||
        plans.any((p) => p.pricePaise <= 0 || p.durationDays <= 0)) {
      return null;
    }
    // Compare exact ratios, avoiding rounding or fabricated savings.
    var best = plans.first;
    for (final p in plans.skip(1)) {
      if (p.pricePaise * best.durationDays <
          best.pricePaise * p.durationDays) {
        best = p;
      }
    }
    final ties = plans.where((p) =>
        p.pricePaise * best.durationDays ==
        best.pricePaise * p.durationDays);
    return ties.length == 1 ? best.id : null;
  }

  void _review(SubscriptionPlan plan) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Plan details', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 20),
                  Text(plan.name, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(plan.indicativePrice,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      )),
                  Text('${plan.durationDays} days · Indicative total price',
                      style: theme.textTheme.bodyMedium),
                  if (plan.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(plan.description),
                  ],
                  const SizedBox(height: 20),
                  const _BenefitsCard(),
                  const SizedBox(height: 16),
                  const _TestAccessNotice(),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.snapshot;
    final theme = Theme.of(context);
    final selected = _selectedPlan;
    final valueId = _lowestDailyCostId;
    return LayoutBuilder(builder: (context, constraints) {
      final inset = constraints.maxWidth > 720
          ? (constraints.maxWidth - 680) / 2
          : 16.0;
      return Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(inset, 12, inset, 20),
                children: [
                  _MembershipHero(snapshot: data),
                  const SizedBox(height: 24),
                  if (!data.premium) ...[
                    Text('Choose your plan', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('One premium membership. Choose the validity that suits you.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        )),
                    const SizedBox(height: 14),
                    if (data.plans.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No plans are currently available.'),
                        ),
                      ),
                    for (final plan in data.plans) ...[
                      _PlanCard(
                        key: ValueKey('subscription-plan-${plan.id}'),
                        plan: plan,
                        selected: selected?.id == plan.id,
                        lowestDailyCost: valueId == plan.id,
                        onTap: () => setState(() => _selectedId = plan.id),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 6),
                  ],
                  const _BenefitsCard(),
                  if (!data.premium) ...[
                    const SizedBox(height: 16),
                    const _TestAccessNotice(),
                  ],
                  if (data.premium || data.manualHistory.isNotEmpty) ...[
                    const SizedBox(height: 26),
                    Text('Complimentary access history',
                        style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (data.manualHistory.isEmpty)
                      const Text('No complimentary grants recorded.'),
                    for (final grant in data.manualHistory)
                      _GrantCard(grant: grant, serverTime: data.serverTime),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: widget.onRefresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh membership'),
                  ),
                ],
              ),
            ),
          ),
          if (selected != null)
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
              ),
              padding: EdgeInsets.fromLTRB(inset, 12, inset, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${selected.name} · ${selected.indicativePrice} / ${selected.durationDays} days',
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => _review(selected),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _heroInk,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    ),
                    child: const Text('Review selected plan'),
                  ),
                  const SizedBox(height: 4),
                  Text('Preview only · Online purchases not enabled',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      )),
                ],
              ),
            ),
        ],
      );
    });
  }
}

class _MembershipHero extends StatelessWidget {
  final SubscriptionSnapshot snapshot;
  const _MembershipHero({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final active = snapshot.premium;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF11162E), Color(0xFF34315B), Color(0xFF48365B)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF7C6680)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -43, top: -50,
            child: IgnorePointer(
              child: Container(
                width: 190, height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold.withAlpha(48), width: 1.2),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 140, height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _gold.withAlpha(12),
                    border: Border.all(color: _gold.withAlpha(40)),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _gold.withAlpha(30),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _gold.withAlpha(128)),
                      ),
                      child: const Icon(Icons.workspace_premium,
                          color: _gold, size: 35),
                    ),
                    const Spacer(),
                    Flexible(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFF163F36) : Colors.white.withAlpha(24),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: active
                              ? const Color(0xFF4B9D79) : Colors.white.withAlpha(55)),
                        ),
                        child: Text(
                          active ? 'Active membership' : 'Free membership',
                          style: TextStyle(
                            color: active ? const Color(0xFFCBFADB) : _cream,
                            fontWeight: FontWeight.w600, fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(active ? 'Premium membership' : 'Unlock Premium',
                    style: const TextStyle(
                      color: _cream, fontSize: 29, fontWeight: FontWeight.w800,
                      height: 1.12, letterSpacing: -0.6,
                    )),
                const SizedBox(height: 9),
                Text(
                  active
                      ? 'Your premium learning resources are unlocked.'
                      : 'Prepare with premium questions, tests and study notes.',
                  style: const TextStyle(color: Color(0xFFE7DFF3),
                      fontSize: 15, height: 1.45),
                ),
                if (active || snapshot.lastExpiry != null) ...[
                  const SizedBox(height: 17),
                  const Divider(color: Color(0x557D7296)),
                  const SizedBox(height: 8),
                  Text(
                    active
                        ? 'Valid until ${_membershipDate(context, snapshot.activeUntil!)}'
                        : 'Previous access ended ${_membershipDate(context, snapshot.lastExpiry!)}',
                    style: const TextStyle(color: _gold, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool selected, lowestDailyCost;
  final VoidCallback onTap;
  const _PlanCard({
    super.key,
    required this.plan,
    required this.selected,
    required this.lowestDailyCost,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? _gold : const Color(0xFF805400);
    final background = selected
        ? (dark ? const Color(0xFF2C2A3D) : const Color(0xFFFFF8E9))
        : colors.surface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(
            color: selected ? accent : colors.outlineVariant,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 25,
                    color: selected ? accent : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.name, style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      )),
                      if (lowestDailyCost) ...[
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: accent.withAlpha(26),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('Lowest price per day',
                              style: TextStyle(color: accent, fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 9,
                        runSpacing: 4,
                        children: [
                          Text(plan.indicativePrice, style: theme.textTheme.headlineSmall?.copyWith(
                            color: selected ? accent : colors.onSurface,
                            fontWeight: FontWeight.w800,
                          )),
                          Text('/ ${plan.durationDays} days',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              )),
                        ],
                      ),
                      if (plan.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(plan.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            )),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const items = [
      (Icons.quiz_outlined, 'Practice questions', 'Access questions marked premium.'),
      (Icons.timer_outlined, 'Daily tests', 'Attempt premium tests and review your results.'),
      (Icons.picture_as_pdf_outlined, 'Study PDFs', 'Access premium study notes and PDFs.'),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What Premium includes', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            for (var i = 0; i < items.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(items[i].$1, color: colors.onPrimaryContainer, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$2, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(items[i].$3, style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      )),
                    ],
                  )),
                ],
              ),
              if (i != items.length - 1) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TestAccessNotice extends StatelessWidget {
  const _TestAccessNotice();
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: colors.onSurfaceVariant, size: 21),
          const SizedBox(width: 10),
          Expanded(child: Text(
            'Prices are indicative. Online purchases are not enabled yet. '
            'For testing, an authorized administrator can grant complimentary access.',
            style: Theme.of(context).textTheme.bodySmall,
          )),
        ],
      ),
    );
  }
}

class _GrantCard extends StatelessWidget {
  final SubscriptionGrant grant;
  final DateTime serverTime;
  const _GrantCard({required this.grant, required this.serverTime});

  @override
  Widget build(BuildContext context) {
    final active = grant.revokedAt == null &&
        (grant.expiresAt?.isAfter(serverTime) ?? false);
    final status = grant.revokedAt != null ? 'Revoked' : active ? 'Active' : 'Ended';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(grant.planName, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 5),
            Text(status, style: TextStyle(
              color: active ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 6),
            Text('Granted ${_membershipDate(context, grant.grantedAt)}'),
            if (grant.revokedAt != null)
              Text('Revoked ${_membershipDate(context, grant.revokedAt!)}')
            else if (grant.expiresAt != null)
              Text('Until ${_membershipDate(context, grant.expiresAt!)}'),
          ],
        ),
      ),
    );
  }
}
