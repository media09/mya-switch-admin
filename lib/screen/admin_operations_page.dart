import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:open_url/open_url.dart';
import '../services/admin_service.dart';
import '../models/admin_operation_policy.dart';

class AdminOperationsPage extends StatefulWidget {
  final String collection;
  final String title;
  final String? typeFilter;
  final String? typeValue;
  final bool automatic;
  final bool showAppBar;
  const AdminOperationsPage({
    super.key, required this.collection, required this.title,
    this.typeFilter, this.typeValue, this.automatic = false, this.showAppBar = true,
  });

  @override
  State<AdminOperationsPage> createState() => _AdminOperationsPageState();
}

class _AdminOperationsPageState extends State<AdminOperationsPage> {
  final _search = TextEditingController();
  String _status = 'pending';
  String _operation = 'all';
  String _term = '';
  int _limit = 50;
  final Set<String> _working = {};

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  bool _sensitive(String key) {
    final k = key.toLowerCase();
    return k.contains('password') || k.contains('pin') || k.contains('cvv') || k.contains('cvc') || k.contains('token') ||
      k.contains('secret') || k.contains('private_key') || k.contains('pin_hash') || k.contains('integrity_signature');
  }

  String _format(dynamic value, [String? field]) {
    if (field != null && _sensitive(field)) return '••••••';
    if (value == null) return '—';
    if (field != null && field.toLowerCase().replaceAll('_', '') == 'cardnumber') {
      final digits = value.toString().replaceAll(RegExp(r'\D'), '');
      return digits.length >= 4 ? '•••• •••• •••• ' + digits.substring(digits.length - 4) : '••••';
    }
    if (value is Timestamp) return value.toDate().toLocal().toString();
    if (value is Map) return value.entries.map((e) => e.key + ': ' + _format(e.value, e.key)).join('\n');
    if (value is List) return value.map((item) => _format(item)).join(', ');
    return value.toString();
  }

  Future<String?> _ask(String title, String label, {bool required = false}) async {
    // Keep input state inside the dialog route. Disposing a controller as soon
    // as showDialog completes can race the route's reverse transition and leave
    // its TextField using a disposed controller (red-screen assertion).
    var input = '';
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          maxLines: 3,
          onChanged: (text) => input = text,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, input.trim()),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || value == null || (required && value.isEmpty)) return null;
    return value;
  }

  Future<void> _act(QueryDocumentSnapshot<Map<String, dynamic>> doc, String action) async {
    final data = doc.data();
    final id = doc.id;
    final isReject = action == 'rejected' || action == 'failed';
    final reason = await _ask(action.toUpperCase(), isReject ? 'Reason (required)' : 'Admin note (optional)', required: isReject);
    if (reason == null || !mounted) return;
    String? reference;
    if (widget.collection == 'withdrawals' && action == 'paid') {
      reference = await _ask('Record payout', 'Payment reference (required)', required: true);
      if (reference == null || reference.isEmpty) return;
    }
    if (widget.collection == 'west_union' && data['type'] == 'receive' && action == 'approved') {
      reference = await _ask('Verify Western Union', 'Provider verification reference (required)', required: true);
      if (reference == null || reference.isEmpty) return;
      final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Confirm external verification'),
        content: const Text('Confirm that you independently verified this MTCN with the provider before crediting the wallet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Verified')),
        ],
      ));
      if (confirmed != true) return;
    }

    setState(() => _working.add(id));
    try {
      if (widget.collection == 'mtn_payments') {
        await AdminService.instance.reviewWalletFundRequest(collection: 'mtn_payments', transactionId: id, status: action, reason: reason);
      } else if (widget.collection == 'west_union' && data['type'] == 'receive') {
        await AdminService.instance.reviewWesternUnionReceive(transactionId: id, decision: action == 'approved' ? 'approve' : 'reject', verificationReference: reference ?? '', adminNote: reason);
      } else if (widget.collection == 'west_union') {
        await AdminService.instance.reviewWalletFundRequest(collection: 'west_union', transactionId: id, status: action, reason: reason);
      } else if (widget.collection == 'transactions') {
        await AdminService.instance.reviewVerto(transactionId: id, status: action == 'approved' ? 'success' : action, adminNote: reason);
      } else if (widget.collection == 'withdrawals') {
        await AdminService.instance.reviewWithdrawal(withdrawalId: id, status: action, rejectionReason: reason, paymentReference: reference ?? '');
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Operation updated: ' + action)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: ' + e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _working.remove(id));
    }
  }

  Widget _field(String key, dynamic value) {
    if (_sensitive(key)) return const SizedBox.shrink();
    final displayValue = _format(value, key);
    final pathField = key.toLowerCase().contains('storagepath') || key.toLowerCase().contains('documenturl') || key.toLowerCase().contains('proof');
    final canOpen = value is String && (value.startsWith('http') || pathField);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 155, child: Text(key, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.w600))),
        Expanded(child: SelectableText(displayValue)),
        if (canOpen) IconButton(icon: const Icon(Icons.open_in_new, color: Color(0xFFF6A623)), onPressed: () async {
          try {
            final link = value.startsWith('http') ? value : await FirebaseStorage.instance.ref(value).getDownloadURL();
            await openUrl(link);
          } catch (e) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to open attachment: ' + e.toString())));
          }
        }),
      ]));
  }

  Widget _card(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final uid = (data['user_id'] ?? data['userId'] ?? '').toString();
    final status = (data['status'] ?? data['payment_status'] ?? 'unknown').toString().toLowerCase();
    final reviewableStatus = status == 'pending' ||
      (widget.collection == 'transactions' && (status == 'processing' || (status == 'failed' && data['refunded'] != true))) ||
      (widget.collection == 'withdrawals' && (['approved', 'processing'].contains(status) || (['rejected', 'failed'].contains(status) && data['refunded'] != true))) ||
      (widget.collection == 'mtn_payments' && status == 'rejected' && data['refunded'] != true) ||
      (widget.collection == 'west_union' && data['type'] == 'send' && status == 'rejected' && data['refunded'] != true) ||
      (widget.collection == 'west_union' && data['type'] == 'receive' && status == 'approved' && data['credited'] != true);
    final canReview = !widget.automatic && reviewableStatus && AdminOperationPolicy.requiresAdminApproval(
      widget.collection,
      operationType: (data['transfer_type'] ?? data['type'])?.toString(),
    );
    final isReceive = widget.collection == 'west_union' && data['type'] == 'receive';
    return Card(margin: const EdgeInsets.only(bottom: 12), child: ExpansionTile(
      title: Text((data['transactionId'] ?? data['transaction_id'] ?? data['withdrawal_id'] ?? doc.id).toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(status.toUpperCase() + ' • ' + (data['amount'] ?? data['send_amount'] ?? data['payout_amount'] ?? data['amount_xaf'] ?? '—').toString() + ' ' + (data['currency'] ?? data['send_currency'] ?? data['wallet_currency'] ?? data['payout_currency'] ?? 'XAF').toString()),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REQUESTING USER', style: TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.bold)),
            _field('User UID', uid.isEmpty ? 'Not stored on this record' : uid),
            if (uid.isNotEmpty) FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
              builder: (context, userSnap) {
                final user = userSnap.data?.data() ?? {};
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ...user.entries.where((entry) => !_sensitive(entry.key))
                      .map((entry) => _field('Profile • ' + entry.key, entry.value)),
                  if (user.isEmpty) ...[
                    _field('Full name', data['fullName'] ?? data['user_name']),
                    _field('Email', data['userEmail']),
                  ],
                ]);
              }),
          ])),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerLeft, child: Text('COMPLETE REQUEST DATA • ' + widget.collection + '/' + doc.id, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.bold))),
        ...data.entries.map((e) => _field(e.key, e.value)),
        if (widget.automatic) const Padding(padding: EdgeInsets.only(top: 12), child: Align(alignment: Alignment.centerLeft, child: Chip(avatar: Icon(Icons.autorenew), label: Text('Automatically processed • no admin approval')))),
        if (canReview) ...[
          const SizedBox(height: 12),
          if (isReceive) const Text('Approval credits the wallet. Verify the MTCN with the provider first.', style: TextStyle(color: Colors.orange)),
          if (isReceive && status == 'approved' && data['credited'] != true)
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'approved'), child: const Text('Reconcile wallet credit')))
          else if (status == 'rejected' && data['refunded'] != true && widget.collection == 'mtn_payments')
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'rejected'), child: const Text('Reconcile wallet refund')))
          else if (status == 'rejected' && data['refunded'] != true && widget.collection == 'west_union' && (data['wallet_debited'] == true || data['payment_method'] == 'fund_account'))
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'rejected'), child: const Text('Reconcile wallet refund')))
          else if (status == 'failed' && data['refunded'] != true && widget.collection == 'transactions')
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'failed'), child: const Text('Reconcile wallet refund')))
          else if (['rejected', 'failed'].contains(status) && data['refunded'] != true && widget.collection == 'withdrawals')
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, status), child: const Text('Reconcile wallet refund')))
          else if (widget.collection == 'transactions') Wrap(spacing: 8, children: [
            if (status == 'pending') OutlinedButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'processing'), child: const Text('Processing')),
            FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'approved'), child: const Text('Mark successful')),
            TextButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'failed'), child: const Text('Fail & refund')),
          ])
          else if (widget.collection == 'withdrawals' && status == 'pending') Wrap(spacing: 8, children: [
            FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'approved'), child: const Text('Approve')),
            OutlinedButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'processing'), child: const Text('Processing')),
            TextButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'rejected'), child: const Text('Reject & refund')),
          ])
          else if (widget.collection == 'withdrawals' && ['approved', 'processing'].contains(status)) Wrap(spacing: 8, children: [
            if (status == 'approved') OutlinedButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'processing'), child: const Text('Processing')),
            TextButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'failed'), child: const Text('Fail & refund')),
          ])
          else if (widget.collection == 'mtn_payments' && status == 'pending' || widget.collection == 'west_union' && status == 'pending') Row(children: [
            Expanded(child: OutlinedButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'rejected'), child: const Text('Reject'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: _working.contains(doc.id) ? null : () => _act(doc, 'approved'), child: const Text('Approve'))),
          ]),
        ],
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => Clipboard.setData(ClipboardData(text: doc.id)), icon: const Icon(Icons.copy), label: const Text('Copy record ID'))),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection(widget.collection);
    final timeField = widget.collection == 'paypal_wallet_topups' ? 'created_at' : 'timestamp';
    query = query.orderBy(timeField, descending: true).limit(_limit);
    return Scaffold(appBar: widget.showAppBar ? AppBar(title: Text(widget.title)) : null, body: Padding(
      padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search transaction, UID, phone or reference', border: OutlineInputBorder()),
          onChanged: (v) => setState(() => _term = v.trim().toLowerCase())),
        const SizedBox(height: 12),
        if (widget.collection == 'mtn_payments') ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _operation,
            decoration: const InputDecoration(labelText: 'Service type', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All wallet services')),
              DropdownMenuItem(value: 'local_transfer', child: Text('Local transfers')),
              DropdownMenuItem(value: 'airtime', child: Text('Airtime / credit purchase')),
              DropdownMenuItem(value: 'bank_transfer', child: Text('Bank transfers')),
              DropdownMenuItem(value: 'prepaid_card', child: Text('Prepaid cards')),
            ],
            onChanged: (v) => setState(() => _operation = v ?? 'all'),
          ),
        ],
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerLeft, child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'pending', label: Text('Pending')),
            ButtonSegment(value: 'approved', label: Text('Approved')),
            ButtonSegment(value: 'rejected', label: Text('Rejected')),
            ButtonSegment(value: 'all', label: Text('All')),
          ], selected: {_status}, onSelectionChanged: (v) => setState(() => _status = v.first))),
        const SizedBox(height: 12),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: query.snapshots(), builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Unable to load ' + widget.title + ': ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final hasMore = snapshot.data!.docs.length == _limit;
          final docs = snapshot.data!.docs.where((doc) {
            final d = doc.data();
            final state = (d['status'] ?? d['payment_status'] ?? '').toString().toLowerCase();
            final statusOk = _status == 'all' ||
              (_status == 'pending' && ['pending','initiating','creating','processing','awaiting_manual_payout','pending_approval'].contains(state)) ||
              (_status == 'approved' && ['approved','success','successful','paid','completed'].contains(state)) ||
              (_status == 'rejected' && ['rejected','failed','cancelled'].contains(state));
            final operationOk = widget.collection != 'mtn_payments' || _operation == 'all' || d['service_type'] == _operation || d['type'] == _operation || (_operation == 'prepaid_card' && d['card'] != null);
            final typeOk = widget.typeFilter == null || d[widget.typeFilter] == widget.typeValue;
            final text = (doc.id + ' ' + d.toString()).toLowerCase();
            return statusOk && operationOk && typeOk && (_term.isEmpty || text.contains(_term));
          }).toList();
          docs.sort((a,b) {
            final at = a.data()[timeField]; final bt = b.data()[timeField];
            return (bt is Timestamp ? bt.millisecondsSinceEpoch : 0).compareTo(at is Timestamp ? at.millisecondsSinceEpoch : 0);
          });
          if (docs.isEmpty) return const Center(child: Text('No records match this filter.'));
          return ListView.builder(itemCount: docs.length + (hasMore ? 1 : 0), itemBuilder: (_, i) {
            if (i == docs.length) return Padding(padding: const EdgeInsets.all(12), child: OutlinedButton.icon(onPressed: () => setState(() => _limit += 50), icon: const Icon(Icons.expand_more), label: const Text('Load 50 more records')));
            return _card(docs[i]);
          });
        })),
      ])));
  }
}
