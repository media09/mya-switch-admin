import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  late Future<Map<String, int>> _summary;

  @override
  void initState() {
    super.initState();
    _summary = _loadSummary();
  }

  Future<int> _count(Query<Map<String, dynamic>> query) async {
    final result = await query.count().get();
    return result.count ?? 0;
  }

  Future<int> _countMatching(
    Query<Map<String, dynamic>> query,
    String field,
    String value,
  ) async {
    final snapshot = await query.limit(500).get();
    return snapshot.docs
        .where((doc) =>
            (doc.data()[field] ?? '').toString().toLowerCase() == value)
        .length;
  }

  Future<Map<String, int>> _loadSummary() async {
    final db = FirebaseFirestore.instance;
    final results = await Future.wait<int>([
      _count(db.collection('users')),
      _count(db.collection('kyc_submissions').where('kycstatus', isEqualTo: 'pending')),
      _count(db.collection('mtn_payments').where('status', isEqualTo: 'pending')),
      _countMatching(db.collection('west_union').where('type', isEqualTo: 'send'), 'status', 'pending'),
      _countMatching(db.collection('west_union').where('type', isEqualTo: 'receive'), 'status', 'pending'),
      _countMatching(db.collection('transactions').where('transfer_type', isEqualTo: 'verto'), 'status', 'pending'),
      _count(db.collectionGroup('bank_accounts').where('status', isEqualTo: 'pending')),
      _count(db.collection('withdrawals').where('status', isEqualTo: 'pending')),
      _countMatching(db.collection('fund_transactions').where('provider', isEqualTo: 'MTN_MOMO'), 'status', 'successful'),
      _count(db.collection('paypal_wallet_topups').where('status', isEqualTo: 'SUCCESSFUL')),
    ]);

    return {
      'users': results[0],
      'kyc': results[1],
      'walletServices': results[2],
      'westernSend': results[3],
      'westernReceive': results[4],
      'verto': results[5],
      'bankAccounts': results[6],
      'withdrawals': results[7],
      'mtnTopups': results[8],
      'paypalTopups': results[9],
    };
  }

  Widget _metric(
    BuildContext context,
    String title,
    int value,
    IconData icon,
    String route, {
    bool attention = false,
  }) {
    final theme = Theme.of(context);
    final color = attention ? Colors.orange : theme.colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushReplacementNamed(context, route),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 21),
                  const Spacer(),
                  Icon(Icons.arrow_outward,
                      size: 15, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value.toString(),
                  maxLines: 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Flexible(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _columnsFor(double width) {
    if (width >= 1100) return 3;
    if (width >= 700) return 2;
    return 2;
  }

  Widget _metricGrid(
    BuildContext context,
    List<Widget> children, {
    required double width,
  }) {
    // A fixed tile height avoids text-dependent RenderFlex overflows on phones.
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: children.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columnsFor(width),
        mainAxisExtent: width < 600 ? 170 : 150,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) => children[index],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(title: const Text('MYA SWITCH Admin')),
      body: FutureBuilder<Map<String, int>>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'Dashboard data could not be loaded: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          setState(() => _summary = _loadSummary()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final d = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              final next = _loadSummary();
              setState(() => _summary = next);
              await next;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Review required',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _metricGrid(context, [
                  _metric(context, 'Pending KYC', d['kyc']!,
                      Icons.verified_user, '/kyc_submissions',
                      attention: d['kyc']! > 0),
                  _metric(context, 'Wallet services', d['walletServices']!,
                      Icons.swap_horiz, '/transactions',
                      attention: d['walletServices']! > 0),
                  _metric(context, 'Western Union send', d['westernSend']!,
                      Icons.public, '/western_send',
                      attention: d['westernSend']! > 0),
                  _metric(context, 'Western Union receive', d['westernReceive']!,
                      Icons.download, '/western_receive',
                      attention: d['westernReceive']! > 0),
                  _metric(context, 'Verto transfers', d['verto']!,
                      Icons.language, '/fundTransfer',
                      attention: d['verto']! > 0),
                  _metric(context, 'Withdrawals', d['withdrawals']!,
                      Icons.account_balance_wallet, '/withdrawals',
                      attention: d['withdrawals']! > 0),
                  _metric(context, 'Bank accounts review', d['bankAccounts']!,
                      Icons.account_balance, '/bank_trans',
                      attention: d['bankAccounts']! > 0),
                  _metric(context, 'Registered users', d['users']!,
                      Icons.people, '/users'),
                ], width: width),
                const SizedBox(height: 24),
                Text(
                  'Automatic payments • monitoring only',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _metricGrid(context, [
                  _metric(context, 'Successful MTN top-ups', d['mtnTopups']!,
                      Icons.phone_android, '/funding'),
                  _metric(context, 'Successful PayPal top-ups',
                      d['paypalTopups']!, Icons.payment, '/funding'),
                ], width: width),
                const SizedBox(height: 12),
                const Text(
                  'Automatic top-ups are confirmed and credited by the payment backend. They never enter the administrator approval queue.',
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _summary = _loadSummary()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh statistics'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
