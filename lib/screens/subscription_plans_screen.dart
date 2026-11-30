import 'package:flutter/material.dart';

class SubscriptionPlansScreen extends StatefulWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  State<SubscriptionPlansScreen> createState() => _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState extends State<SubscriptionPlansScreen> {
  bool _annual = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose your plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF211C4A), Color(0xFF163D5B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('OPTIMAL · STUDENT ACCESS', style: theme.textTheme.labelSmall?.copyWith(color: const Color(0xFF75E8F2), fontWeight: FontWeight.w900, letterSpacing: .55)),
              const SizedBox(height: 10),
              Text('Choose what helps you learn best.', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 23)),
              const SizedBox(height: 6),
              const Text('Plans are shown in Naira for the initial Nigeria launch. International pricing can be added later.'),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: const Color(0xFF24203D), borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Expanded(child: _BillingChoice(label: 'Monthly', selected: !_annual, onTap: () => setState(() => _annual = false))),
              Expanded(child: _BillingChoice(label: 'Annual', badge: 'SAVE 30%', selected: _annual, onTap: () => setState(() => _annual = true))),
            ]),
          ),
          const SizedBox(height: 9),
          Center(child: Text('Draft pricing · confirm before enabling real payments', style: theme.textTheme.labelSmall?.copyWith(color: const Color(0xFF75E8F2)))),
          const SizedBox(height: 18),
          _PlanCard(
            icon: Icons.menu_book_outlined,
            title: 'Basic Access',
            subtitle: 'Essential learning companion',
            price: '₦0',
            period: 'forever',
            features: const ['20 AI assistant requests per day', 'Standard lecture-note reader', 'Public community class access'],
            action: 'Current plan',
            muted: true,
          ),
          const SizedBox(height: 12),
          _PlanCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Student Plus',
            subtitle: 'Most popular for active study',
            price: _annual ? '₦18,000' : '₦1,500',
            period: _annual ? 'per year · ₦1,500/month billed annually' : 'per month',
            recommended: true,
            features: const ['Unlimited AI study assistant', 'Offline lecture recordings and resources', 'Past questions and mock practice', 'Research Workspace projects'],
            action: 'Continue to checkout',
            onAction: () => _showCheckoutPreview(context, 'Student Plus'),
          ),
          const SizedBox(height: 12),
          _PlanCard(
            icon: Icons.workspace_premium_outlined,
            title: 'Premium',
            subtitle: 'Research and advanced learning',
            price: _annual ? '₦46,200' : '₦3,850',
            period: _annual ? 'per year · ₦3,850/month billed annually' : 'per month',
            features: const ['Everything in Student Plus', 'Extended Research Workspace tools', 'Priority learning support', 'Advanced downloads and archives'],
            action: 'Choose Premium',
            onAction: () => _showCheckoutPreview(context, 'Premium'),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF171431), borderRadius: BorderRadius.circular(16)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lock_outline, color: Color(0xFF75E8F2)),
              SizedBox(width: 10),
              Expanded(child: Text('Secure payment setup is coming next. Card, bank transfer, and USSD will be handled by a verified payment provider; OPTIMAL will never store your card details.')),
            ]),
          ),
        ],
      ),
    );
  }

  void _showCheckoutPreview(BuildContext context, String plan) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 18),
          Text('$plan checkout', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('The checkout design is ready. Real payment activation needs your chosen provider account, verified business details, final prices, and server-side payment verification.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Okay')),
        ]),
      ),
    );
  }
}

class _BillingChoice extends StatelessWidget {
  const _BillingChoice({required this.label, required this.selected, required this.onTap, this.badge});
  final String label; final String? badge; final bool selected; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF6D55FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : null,
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF66DDE9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 8,
                  color: Color(0xFF0D0B20),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.icon, required this.title, required this.subtitle, required this.price, required this.period, required this.features, required this.action, this.recommended = false, this.muted = false, this.onAction});
  final IconData icon; final String title, subtitle, price, period, action; final List<String> features; final bool recommended, muted; final VoidCallback? onAction;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: recommended ? const Color(0xFF2B2453) : const Color(0xFF171431), borderRadius: BorderRadius.circular(19), border: Border.all(color: recommended ? const Color(0xFF6D55FF) : Colors.white.withValues(alpha: .07))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: recommended ? const Color(0xFF6D55FF).withValues(alpha: .35) : const Color(0xFF3A3654), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: recommended ? const Color(0xFF75E8F2) : Colors.white70)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)), Text(subtitle, style: Theme.of(context).textTheme.bodySmall)])), if (recommended) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: const Color(0xFF66DDE9), borderRadius: BorderRadius.circular(14)), child: const Text('RECOMMENDED', style: TextStyle(fontSize: 9, color: Color(0xFF0D0B20), fontWeight: FontWeight.w900))) ]), const SizedBox(height: 16), RichText(text: TextSpan(style: Theme.of(context).textTheme.bodyMedium, children: [TextSpan(text: price, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)), TextSpan(text: '  $period') ])), const SizedBox(height: 14), ...features.map((feature) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.check_circle_outline, size: 17, color: recommended ? const Color(0xFF75E8F2) : Colors.white70), const SizedBox(width: 8), Expanded(child: Text(feature, style: Theme.of(context).textTheme.bodySmall))]))), const SizedBox(height: 8), SizedBox(width: double.infinity, child: muted ? OutlinedButton(onPressed: null, child: Text(action)) : FilledButton(onPressed: onAction, child: Text(action))) ]));
}
