import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_url/open_url.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/admin_service.dart';

class KYCSubmissionsPage extends StatefulWidget {
  const KYCSubmissionsPage({super.key});
  @override
  State<KYCSubmissionsPage> createState() => _KYCSubmissionsPageState();
}

class _KYCSubmissionsPageState extends State<KYCSubmissionsPage> {
  final _search = TextEditingController();
  String _status = 'pending';
  String _query = '';
  int _limit = 50;
  bool _busy = false;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  String _value(dynamic value) {
    if (value == null) return '—';
    if (value is Timestamp) return value.toDate().toLocal().toString();
    if (value is Map || value is List) return value.toString();
    return value.toString();
  }

  bool _sensitive(String key) {
    final k = key.toLowerCase();
    return k.contains('password') || k.contains('pin') || k.contains('cvv') || k.contains('cvc') || k.contains('token') ||
        k.contains('secret') || k.contains('private_key') || k.contains('pin_hash');
  }

  Future<String?> _reason(String decision) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(decision == 'approved' ? 'Approve KYC' : 'Reject KYC'),
      content: TextField(controller: controller, maxLines: 3, decoration: InputDecoration(
        labelText: decision == 'rejected' ? 'Rejection reason (required)' : 'Admin note (optional)',
        border: const OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Confirm')),
      ],
    ));
    controller.dispose();
    if (result == null || (decision == 'rejected' && result.isEmpty)) return null;
    return result;
  }

  Future<void> _review(String id, String decision) async {
    final reason = await _reason(decision);
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await AdminService.instance.reviewKyc(submissionId: id, decision: decision, reason: reason);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('KYC ' + decision + ' successfully.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Review failed: ' + e.toString()), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _field(String key, dynamic value) {
    if (_sensitive(key)) return const SizedBox.shrink();
    final text = _value(value);
    final pathField = key.toLowerCase().contains('storagepath') || key.toLowerCase().contains('documenturl') || key.toLowerCase().contains('video');
    final link = value is String && (value.startsWith('http') || pathField);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 150, child: Text(key, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.w600))),
        Expanded(child: SelectableText(text)),
        if (link) IconButton(tooltip: 'Open document', icon: const Icon(Icons.open_in_new, color: Color(0xFFF6A623)), onPressed: () async {
          try {
            final url = text.startsWith('http') ? text : await FirebaseStorage.instance.ref(text).getDownloadURL();
            await openUrl(url);
          } catch (e) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to open document: ' + e.toString())));
          }
        }),
      ]));
  }

  Widget _card(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final uid = (data['user_id'] ?? data['userId'] ?? '').toString();
    final status = (data['kycstatus'] ?? 'pending').toString().toLowerCase();
    return Card(margin: const EdgeInsets.only(bottom: 12), child: ExpansionTile(
      title: Text((data['fullName'] ?? data['full_name'] ?? 'KYC submission').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('Status: ' + status.toUpperCase() + ' • UID: ' + (uid.isEmpty ? 'Missing' : uid)),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        if (uid.isNotEmpty) FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
          builder: (context, snap) {
            final user = snap.data?.data() ?? <String, dynamic>{};
            return Container(width: double.infinity, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('SUBMITTING USER', style: TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.bold)),
                _field('User UID', uid),
                ...user.entries.where((entry) => !_sensitive(entry.key))
                    .map((entry) => _field('Profile • ' + entry.key, entry.value)),
                if (user.isEmpty) ...[
                  _field('Full name', data['fullName']),
                  _field('Email', data['email']),
                  _field('Phone', data['phone']),
                ],
              ]));
          }),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerLeft, child: Text('SUBMISSION DATA • ' + doc.id, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.bold))),
        ...data.entries.map((e) => _field(e.key, e.value)),
        if (status == 'pending') ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _review(doc.id, 'rejected'), icon: const Icon(Icons.close, color: Colors.red), label: const Text('Reject', style: TextStyle(color: Colors.red)))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton.icon(onPressed: _busy ? null : () => _review(doc.id, 'approved'), icon: const Icon(Icons.check), label: const Text('Approve'))),
          ]),
        ],
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          onPressed: () => Clipboard.setData(ClipboardData(text: doc.id)),
          icon: const Icon(Icons.copy), label: const Text('Copy submission ID'))),
      ]));
  }

  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection('kyc_submissions')
        .orderBy('timestamp', descending: true).limit(_limit);
    return Scaffold(appBar: AppBar(title: const Text('KYC review')), body: Padding(
      padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search name, email, UID or submission ID', border: OutlineInputBorder()),
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase())),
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
          if (snapshot.hasError) return Center(child: Text('Unable to load KYC: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final hasMore = snapshot.data!.docs.length == _limit;
          final docs = snapshot.data!.docs.where((doc) {
            if (_query.isEmpty) return true;
            final d = doc.data();
            final state = (d['kycstatus'] ?? 'pending').toString().toLowerCase();
            if (_status != 'all' && state != _status) return false;
            final uid = (d['user_id'] ?? '').toString();
            final name = (d['fullName'] ?? '').toString();
            final email = (d['email'] ?? '').toString();
            final phone = (d['phone'] ?? '').toString();
            return (doc.id + ' ' + uid + ' ' + name + ' ' + email + ' ' + phone).toLowerCase().contains(_query);
          }).toList();
          docs.sort((a, b) {
            final at = a.data()['timestamp']; final bt = b.data()['timestamp'];
            final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
            final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
            return bm.compareTo(am);
          });
          if (docs.isEmpty) return const Center(child: Text('No KYC submissions in this filter.'));
          return ListView.builder(itemCount: docs.length + (hasMore ? 1 : 0), itemBuilder: (_, i) {
            if (i == docs.length) return Padding(padding: const EdgeInsets.all(12), child: OutlinedButton.icon(onPressed: () => setState(() => _limit += 50), icon: const Icon(Icons.expand_more), label: const Text('Load 50 more submissions')));
            return _card(docs[i]);
          });
        })),
      ])));
  }
}
