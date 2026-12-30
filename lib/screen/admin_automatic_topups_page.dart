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
      body: const TabBarView(children: [
        AdminOperationsPage(collection: 'fund_transactions', title: 'MTN top-ups', automatic: true, showAppBar: false),
        AdminOperationsPage(collection: 'paypal_wallet_topups', title: 'PayPal top-ups', automatic: true, showAppBar: false),
      ]),
    ),
  );
}
