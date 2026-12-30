import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AllUsersKYCStatusPage extends StatefulWidget {
  const AllUsersKYCStatusPage({super.key});
  @override
  State<AllUsersKYCStatusPage> createState() => _AllUsersKYCStatusPageState();
}

class _AllUsersKYCStatusPageState extends State<AllUsersKYCStatusPage> {
  final _search = TextEditingController();
  String _query = '';
  String _status = 'all';
  int _limit = 50;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  bool _sensitive(String key) {
    final k = key.toLowerCase();
    return k.contains('password') || k.contains('pin') || k.contains('cvv') || k.contains('cvc') || k.contains('token') ||
        k.contains('secret') || k.contains('private_key') || k.contains('pin_hash');
  }

  String _format(dynamic value) {
    if (value == null) return '—';
    if (value is Timestamp) return value.toDate().toLocal().toString();
    return value.toString();
  }

  Widget _field(String label, dynamic value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 170, child: Text(label, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.w600))),
      Expanded(child: SelectableText(_format(value))),
    ]),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Users management')),
    body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
      TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search by name, email, phone or UID', border: OutlineInputBorder()),
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase())),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'all', label: Text('All')),
          ButtonSegment(value: 'approved', label: Text('KYC approved')),
          ButtonSegment(value: 'pending', label: Text('KYC pending')),
          ButtonSegment(value: 'rejected', label: Text('KYC rejected')),
        ], selected: {_status}, onSelectionChanged: (v) => setState(() => _status = v.first))),
      const SizedBox(height: 12),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').limit(_limit).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Unable to load users: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final hasMore = snapshot.data!.docs.length == _limit;
          final docs = snapshot.data!.docs.where((doc) {
            final d = doc.data();
            final status = (d['kycstatus'] ?? 'not submitted').toString().toLowerCase();
            final matchStatus = _status == 'all' || status == _status;
            final text = (doc.id + ' ' + (d['fullName'] ?? '').toString() + ' ' +
              (d['email'] ?? '').toString() + ' ' + (d['phone'] ?? '').toString()).toLowerCase();
            return matchStatus && (_query.isEmpty || text.contains(_query));
          }).toList();
          docs.sort((a,b) => (a.data()['fullName'] ?? '').toString().compareTo((b.data()['fullName'] ?? '').toString()));
          if (docs.isEmpty) return const Center(child: Text('No users match this filter.'));
          return ListView.builder(itemCount: docs.length + (hasMore ? 1 : 0), itemBuilder: (context, index) {
            if (index == docs.length) return Padding(padding: const EdgeInsets.all(12), child: OutlinedButton.icon(onPressed: () => setState(() => _limit += 50), icon: const Icon(Icons.expand_more), label: const Text('Load 50 more users')));
            final doc = docs[index]; final data = doc.data();
            final name = (data['fullName'] ?? 'User').toString();
            final status = (data['kycstatus'] ?? 'not submitted').toString().toLowerCase();
            return Card(margin: const EdgeInsets.only(bottom: 10), child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: const Color(0xFFF6A623), foregroundColor: Colors.black, child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text((data['email'] ?? 'No email').toString() + ' • ' + status.toUpperCase()),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Row(children: [
                  const Text('Firebase UID', style: TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Expanded(child: SelectableText(doc.id)),
                  IconButton(tooltip: 'Copy UID', onPressed: () => Clipboard.setData(ClipboardData(text: doc.id)), icon: const Icon(Icons.copy)),
                ]),
                const Divider(),
                ...data.entries.where((e) => !_sensitive(e.key)).map((e) => _field(e.key, e.value)),
                const Divider(),
                Align(alignment: Alignment.centerLeft, child: Text('KYC submissions', style: Theme.of(context).textTheme.titleMedium)),
                SizedBox(height: 220, child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('kyc_submissions').where('user_id', isEqualTo: doc.id).snapshots(),
                  builder: (context, kyc) {
                    if (kyc.hasError) return Text('KYC history unavailable: ' + kyc.error.toString());
                    if (!kyc.hasData) return const Center(child: CircularProgressIndicator());
                    if (kyc.data!.docs.isEmpty) return const Align(alignment: Alignment.centerLeft, child: Text('No KYC submission found.'));
                    final entries = kyc.data!.docs;
                    entries.sort((a,b) {
                      final at = a.data()['timestamp']; final bt = b.data()['timestamp'];
                      return (bt is Timestamp ? bt.millisecondsSinceEpoch : 0).compareTo(at is Timestamp ? at.millisecondsSinceEpoch : 0);
                    });
                    return ListView.builder(itemCount: entries.length, itemBuilder: (_, i) {
                      final item = entries[i]; final v = item.data();
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Submission ' + item.id),
                        subtitle: Text((v['kycstatus'] ?? 'pending').toString().toUpperCase() + ' • ' + _format(v['timestamp'])),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, '/kyc_submissions'),
                      );
                    });
                  },
                )),
              ],
            ));
          });
        },
      )),
    ])),
  );
}
