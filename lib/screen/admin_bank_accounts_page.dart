import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:open_url/open_url.dart';
import '../services/admin_service.dart';

class AdminBankAccountsPage extends StatefulWidget {
  const AdminBankAccountsPage({super.key});
  @override
  State<AdminBankAccountsPage> createState() => _AdminBankAccountsPageState();
}

class _AdminBankAccountsPageState extends State<AdminBankAccountsPage> {
  bool _busy = false;
  int _limit = 50;
  Future<void> _review(String uid, String id, String decision) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(decision == 'approved' ? 'Approve bank account' : 'Reject bank account'),
      content: TextField(controller: controller, maxLines: 3, decoration: InputDecoration(
        labelText: decision == 'rejected' ? 'Rejection reason (required)' : 'Admin note (optional)',
        border: const OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Confirm')),
      ],
    ));
    controller.dispose();
    if (reason == null || (decision == 'rejected' && reason.isEmpty)) return;
    setState(() => _busy = true);
    try {
      await AdminService.instance.reviewBankAccount(userId: uid, accountId: id, decision: decision, reason: reason);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bank account ' + decision)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _open(String path) async {
    try {
      final url = path.startsWith('http') ? path : await FirebaseStorage.instance.ref(path).getDownloadURL();
      await openUrl(url);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cannot open document: ' + e.toString())));
    }
  }

  String _v(dynamic v) => v == null ? '—' : v is Timestamp ? v.toDate().toLocal().toString() : v.toString();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('User bank accounts review')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collectionGroup('bank_accounts').orderBy('createdAt', descending: true).limit(_limit).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Unable to load bank accounts: ' + snapshot.error.toString()));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs.where((d) => (d.data()['status'] ?? 'pending').toString().toLowerCase() == 'pending').toList();
        docs.sort((a,b) {
          final at=a.data()['createdAt']; final bt=b.data()['createdAt'];
          return (bt is Timestamp ? bt.millisecondsSinceEpoch : 0).compareTo(at is Timestamp ? at.millisecondsSinceEpoch : 0);
        });
        if (docs.isEmpty) return const Center(child: Text('No pending bank accounts.'));
        return ListView.builder(padding: const EdgeInsets.all(16), itemCount: docs.length + (docs.length == _limit ? 1 : 0), itemBuilder: (context, index) {
          if (index == docs.length) return OutlinedButton.icon(onPressed: () => setState(() => _limit += 50), icon: const Icon(Icons.expand_more), label: const Text('Load 50 more accounts'));
          final doc=docs[index]; final data=doc.data();
          final userRef=doc.reference.parent.parent;
          final uid=userRef?.id ?? (data['userId'] ?? '').toString();
          return Card(margin: const EdgeInsets.only(bottom: 12), child: ExpansionTile(
            title: Text((data['bankName'] ?? 'Bank account').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text((data['accountHolderName'] ?? 'Unknown holder').toString() + ' • UID: ' + uid),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              if (uid.isNotEmpty) FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(
                future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
                builder: (context, user) {
                  final profile=user.data?.data() ?? {};
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ACCOUNT OWNER', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                    Text('UID: ' + uid),
                    ...profile.entries.where((entry) {
                      final key = entry.key.toLowerCase();
                      return !key.contains('password') && !key.contains('pin') &&
                        !key.contains('token') && !key.contains('secret') &&
                        !key.contains('private_key') && !key.contains('cvv') && !key.contains('cvc');
                    }).map((entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(entry.key + ': ' + _v(entry.value)),
                    )),
                  ]);
                }),
              const Divider(),
              ...data.entries.map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 160, child: Text(e.key, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600))),
                  Expanded(child: SelectableText(_v(e.value))),
                  if ((e.key.toLowerCase().contains('storagepath') || e.key.toLowerCase().contains('documenturl')) && e.value is String && (e.value as String).isNotEmpty)
                    IconButton(icon: const Icon(Icons.open_in_new), onPressed: () => _open(e.value as String)),
                ]))),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: _busy || uid.isEmpty ? null : () => _review(uid, doc.id, 'rejected'), child: const Text('Reject'))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(onPressed: _busy || uid.isEmpty ? null : () => _review(uid, doc.id, 'approved'), child: const Text('Approve'))),
              ]),
            ],
          ));
        });
      },
    ),
  );
}
