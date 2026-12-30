import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class MtnToPrepaidCardPage extends StatefulWidget {
  const MtnToPrepaidCardPage({super.key});

  @override
  State<MtnToPrepaidCardPage> createState() => _MtnToPrepaidCardPageState();
}

class _MtnToPrepaidCardPageState extends State<MtnToPrepaidCardPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  String searchStatus = '';
  int itemsPerPage = 10;
  int currentPage = 0;

  final TextEditingController cardNumberSearchController = TextEditingController();
  String cardNumberSearch = '';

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
          'PREPAID CARD',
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
                const Text(
                  'Filter by Status:',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: searchStatus.isEmpty ? null : searchStatus,
                  hint: const Text(
                    'All',
                    style: TextStyle(color: Colors.white),
                  ),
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
                    controller: cardNumberSearchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search by Card Number or Document ID',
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
                            cardNumberSearch =
                                cardNumberSearchController.text.trim().toLowerCase();
                            currentPage = 0;
                          });
                        },
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        cardNumberSearch = value.trim().toLowerCase();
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
                    .collection('mtn_payments')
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

                  // ✅ Apply both filters here
                 docs = docs.where((doc) {
  final data = doc.data() as Map<String, dynamic>;
  final status = (data['status'] ?? '').toString().toLowerCase();
  final cardNumber = (data['cardNumber'] ?? '').toString().toLowerCase();
  final docId = doc.id.toLowerCase();

  final matchesStatus = searchStatus.isEmpty || status == searchStatus;
  final matchesCard = cardNumberSearch.isEmpty || cardNumber.contains(cardNumberSearch);
  final matchesDocId = cardNumberSearch.isEmpty || docId.contains(cardNumberSearch);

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
                                    DataColumn(label: Text('Phone', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Card', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Card Number', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Cardholder', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Amount', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Fee', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Total', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Note', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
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
                                        DataCell(Text(data['phone'] ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['card'] ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['cardNumber'] ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['cardHolder'] ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['amount']?.toString() ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['fee']?.toString() ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['total']?.toString() ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(data['note']?.toString() ?? '-', style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(formatTimestamp(data['timestamp']), style: const TextStyle(color: Colors.white))),
                                        DataCell(Text(status.toUpperCase(), style: TextStyle(color: status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange, fontWeight: FontWeight.bold))),
                                        DataCell(
                                          isPending
                                              ? PopupMenuButton<String>(
                                                  icon: const Icon(Icons.more_vert, color: Colors.orange),
                                                  onSelected: (value) async {
                                                    if (value == 'approve' || value == 'reject') {
                                                      await firestore.collection('mtn_payments').doc(doc.id).update({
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

                      // SMALL SCREENS – list view layout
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
                                  infoRow('Phone', data['phone']),
                                  infoRow('Card', data['card']),
                                  infoRow('Card Number', data['cardNumber']),
                                  infoRow('Cardholder', data['cardHolder']),
                                  infoRow('Amount', data['amount']?.toString()),
                                  infoRow('Fee', data['fee']?.toString()),
                                  infoRow('Total', data['total']?.toString()),
                                  infoRow('Note', data['note']),
                                  infoRow('Timestamp', formatTimestamp(data['timestamp'])),
                                  Row(
                                    children: [
                                      Text('Status: ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color: status == 'approved'
                                              ? Colors.green
                                              : (status == 'rejected' ? Colors.red : Colors.orange),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (isPending)
                                        PopupMenuButton<String>(
                                          icon: const Icon(Icons.more_vert, color: Colors.orange),
                                          onSelected: (value) async {
                                            if (value == 'approve' || value == 'reject') {
                                              await firestore.collection('mtn_payments').doc(doc.id).update({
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