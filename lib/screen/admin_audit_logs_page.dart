import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminAuditLogsPage extends StatefulWidget {
  const AdminAuditLogsPage({super.key});
  @override
  State<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends State<AdminAuditLogsPage> {
  final _search = TextEditingController();
  String _term = '';
  int _limit = 50;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  String _format(dynamic value) {
    if (value == null) return '—';
    if (value is Timestamp) return value.toDate().toLocal().toString();
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance.collection('admin_audit_logs')
        .orderBy('created_at', descending: true).limit(_limit);
    return Scaffold(
      appBar: AppBar(title: const Text('Administrator audit logs')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(controller: _search, decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search), labelText: 'Search admin, user, action or record ID', border: OutlineInputBorder()),
          onChanged: (value) => setState(() => _term = value.trim().toLowerCase())),
        const SizedBox(height: 12),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Audit logs unavailable: ' + snapshot.error.toString()));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snapshot.data!.docs.where((doc) => _term.isEmpty || (doc.id + ' ' + doc.data().toString()).toLowerCase().contains(_term)).toList();
            if (docs.isEmpty) return const Center(child: Text('No audit events found.'));
            return ListView.builder(itemCount: docs.length + (docs.length == _limit ? 1 : 0), itemBuilder: (context, index) {
              if (index == docs.length) return OutlinedButton.icon(
                onPressed: () => setState(() => _limit += 50),
                icon: const Icon(Icons.expand_more), label: const Text('Load 50 more events'));
              final doc = docs[index];
              final data = doc.data();
              return Card(margin: const EdgeInsets.only(bottom: 10), child: ExpansionTile(
                leading: const Icon(Icons.history, color: Color(0xFFF6A623)),
                title: Text((data['action'] ?? 'Admin action').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(_format(data['created_at']) + ' • User: ' + (data['user_id'] ?? '—').toString()),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  ...data.entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 145, child: Text(entry.key, style: const TextStyle(color: Color(0xFFF6A623), fontWeight: FontWeight.w600))),
                      Expanded(child: SelectableText(_format(entry.value))),
                    ]),
                  )),
                  Align(alignment: Alignment.centerLeft, child: SelectableText('Audit document: ' + doc.id)),
                ],
              ));
            });
          },
        )),
      ])),
    );
  }
}
