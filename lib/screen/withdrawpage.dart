import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class WithdrawPageTrans extends StatefulWidget {
  const WithdrawPageTrans({super.key});

  @override
  State<WithdrawPageTrans> createState() => _WithdrawPageTransState();
}

class _WithdrawPageTransState extends State<WithdrawPageTrans> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  String searchStatus = '';
  int itemsPerPage = 10;
  int currentPage = 0;

  final TextEditingController phoneSearchController = TextEditingController();
  String phoneSearch = '';

  String formatTimestamp(Timestamp? ts) {
    if (ts == null) return '-';
    final date = ts.toDate();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              value ?? '-',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              children: [
                const Text('Filter by Status:', style: TextStyle(color: Colors.white)),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: searchStatus.isEmpty ? null : searchStatus,
                  hint: const Text('All', style: TextStyle(color: Colors.white)),
                  dropdownColor: Colors.black,
                  style: const TextStyle(color: Colors.white),
                  items: ['approved', 'rejected', 'pending']
                      .map((status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      searchStatus = value ?? '';
                      currentPage = 0;
                    });
                  },
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: TextField(
                    controller: phoneSearchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search by phone Number or Document ID',
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.grey[800],
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search, color: Colors.orange),
                        onPressed: () {
                          setState(() {
                            phoneSearch =
                                phoneSearchController.text.trim().toLowerCase();
                            currentPage = 0;
                          });
                        },
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        phoneSearch = value.trim().toLowerCase();
                        currentPage = 0;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: firestore
                    .collection('withdrawals')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading transactions: ${snapshot.error}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.orange),
                    );
                  }

                  List<QueryDocumentSnapshot> docs = snapshot.data!.docs;

                 docs = docs.where((doc) {
  final data = doc.data() as Map<String, dynamic>;
  final status = (data['status'] ?? '').toString().toLowerCase();
  final phone = (data['phone'] ?? '').toString().toLowerCase();
  final docId = doc.id.toLowerCase();

  final matchesStatus = searchStatus.isEmpty || status == searchStatus;
  final matchesCard = phoneSearch.isEmpty || phone.contains(phoneSearch);
  final matchesDocId = phoneSearch.isEmpty || docId.contains(phoneSearch);

  return matchesStatus && (matchesCard || matchesDocId);
}).toList();

                  final totalPages = (docs.length / itemsPerPage).ceil();
                  final paginatedDocs =
                      docs.skip(currentPage * itemsPerPage).take(itemsPerPage).toList();

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth > 800) {
                        return Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: MaterialStateProperty.all(
                                    Colors.orange.withOpacity(0.9),
                                  ),
                                  dataRowColor: MaterialStateProperty.all(
                                    Colors.grey[900],
                                  ),
                                  columns: const [
                                    DataColumn(label: Text('Doc ID', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('phone', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Full Name', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Amount', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Fee', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Total', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Method', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Credited', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Timestamp', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Status', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Actions', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                  ],
                                  rows: paginatedDocs.map((doc) {
                                    final data = doc.data() as Map<String, dynamic>;
                                    final status = (data['status'] ?? 'pending').toString().toLowerCase();
                                    final isPending = status == 'pending';

                                    return DataRow(
                                      cells: [
                                        DataCell(Text(doc.id, style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['phone']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['full_name']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['amount']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['fee']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['total']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['method']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text('${data['credited']}', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(formatTimestamp(data['timestamp']), style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(status.toUpperCase(), style: TextStyle(color: status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange, fontWeight: FontWeight.bold))),
                                        DataCell(
                                          isPending
                                              ? PopupMenuButton<String>(
                                                  icon: const Icon(Icons.more_vert, color: Colors.orange),
                                                  onSelected: (value) async {
                                                    if (value == 'approve' || value == 'reject') {
                                                      await firestore.collection('withdrawals').doc(doc.id).update({
                                                        'status': value == 'approve' ? 'approved' : 'rejected',
                                                      });
                                                    }
                                                  },
                                                  itemBuilder: (context) => const [
                                                    PopupMenuItem(value: 'approve', child: Text('Approve')),
                                                    PopupMenuItem(value: 'reject', child: Text('Reject')),
                                                  ],
                                                )
                                              : const SizedBox(),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.arrow_back, color: Colors.orange),
                                  onPressed: currentPage > 0 ? () => setState(() => currentPage--) : null,
                                ),
                                Text('Page ${currentPage + 1} of $totalPages', style: const TextStyle(color: Colors.white)),
                                IconButton(
                                  icon: const Icon(Icons.arrow_forward, color: Colors.orange),
                                  onPressed: currentPage < totalPages - 1 ? () => setState(() => currentPage++) : null,
                                ),
                              ],
                            ),
                          ],
                        );
                      }

                      // SMALL SCREEN LIST VIEW
                      return ListView.builder(
                        itemCount: paginatedDocs.length,
                        itemBuilder: (context, index) {
                          final doc = paginatedDocs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final status = (data['status'] ?? 'pending').toString().toLowerCase();
                          final isPending = status == 'pending';

                          return Card(
                            color: Colors.grey[900],
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  infoRow('Document ID', doc.id),
                                  infoRow('phone', '${data['phone']}'),
                                  infoRow('Full Name', '${data['full_name']}'),
                                  infoRow('Amount', '${data['amount']}'),
                                  infoRow('Fee', '${data['fee']}'),
                                  infoRow('Total', '${data['total']}'),
                                  infoRow('Credited', '${data['credited']}'),
                                  infoRow('Method', '${data['method']}'),
                                  infoRow('Timestamp', formatTimestamp(data['timestamp'])),
                                  Row(
                                    children: [
                                      Text('Status: ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color: status == 'approved' ? Colors.green : (status == 'rejected' ? Colors.red : Colors.orange),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (isPending)
                                        PopupMenuButton<String>(
                                          icon: const Icon(Icons.more_vert, color: Colors.orange),
                                          onSelected: (value) async {
                                            if (value == 'approve' || value == 'reject') {
                                              await firestore.collection('withdrawals').doc(doc.id).update({
                                                'status': value == 'approve' ? 'approved' : 'rejected',
                                              });
                                            }
                                          },
                                          itemBuilder: (context) => const [
                                            PopupMenuItem(value: 'approve', child: Text('Approve')),
                                            PopupMenuItem(value: 'reject', child: Text('Reject')),
                                          ],
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// infoRow hintText docs.where