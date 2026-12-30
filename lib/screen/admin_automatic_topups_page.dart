import 'package:flutter/material.dart';
import 'admin_operations_page.dart';

class AdminAutomaticTopUpsPage extends StatelessWidget {
  const AdminAutomaticTopUpsPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Automatic wallet top-ups'),
        bottom: const TabBar(tabs: [
          Tab(text: 'MTN Mobile Money'),
          Tab(text: 'PayPal'),
        ]),
      ),
      body: const Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Text('These top-ups are confirmed and credited by the payment backend. “PENDING_APPROVAL” on a PayPal order means checkout/capture is still pending — it is not an administrator approval task. This area is monitoring only.',
            style: TextStyle(color: Colors.orange), textAlign: TextAlign.center),
        ),
        Expanded(child: TabBarView(children: [
          AdminOperationsPage(collection: 'fund_transactions', title: 'MTN top-ups', typeFilter: 'provider', typeValue: 'MTN_MOMO', automatic: true, showAppBar: false),
          AdminOperationsPage(collection: 'paypal_wallet_topups', title: 'PayPal top-ups', automatic: true, showAppBar: false),
        ])),
      ]),
    ),
  );
}
