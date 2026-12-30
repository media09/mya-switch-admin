import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Funding extends StatefulWidget {
  const Funding({super.key});

  @override
  State<Funding> createState() => _FundingState();
}

class _FundingState extends State<Funding> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  int itemsPerPage = 10;
  int currentPage = 0;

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
          'WALLET SUCCESSFUL TRANS',
          style: TextStyle(color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: firestore
                    .collection('fund_transactions')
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

                  final totalPages = (docs.length / itemsPerPage).ceil();
                  if (currentPage >= totalPages && totalPages > 0) {
                    currentPage = totalPages - 1;
                  }

                  final paginatedDocs =
                      docs.skip(currentPage * itemsPerPage).take(itemsPerPage).toList();

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      // 🖥 Large screens (table layout)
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
                                    DataColumn(
                                        label: Text('User ID',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                    DataColumn(
                                        label: Text('Transaction ID',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                    DataColumn(
                                        label: Text('Amount',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                    DataColumn(
                                        label: Text('Fee',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                    DataColumn(
                                        label: Text('Total',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                    DataColumn(
                                        label: Text('Timestamp',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold))),
                                  ],
                                  rows: paginatedDocs.map((doc) {
                                    final data = doc.data() as Map<String, dynamic>;

                                    return DataRow(
                                      cells: [
                                        DataCell(Text(
                                            data['user_id']?.toString() ?? '-',
                                            style: const TextStyle(
                                                color: Colors.white))),
                                        DataCell(Text(
                                            data['transactionId']?.toString() ?? '-',
                                            style: const TextStyle(
                                                color: Colors.white))),
                                        DataCell(Text(
                                            data['amount']?.toString() ?? '-',
                                            style: const TextStyle(
                                                color: Colors.white))),
                                        DataCell(Text(
                                            data['fee']?.toString() ?? '-',
                                            style: const TextStyle(
                                                color: Colors.white))),
                                        DataCell(Text(
                                            data['total']?.toString() ?? '-',
                                            style: const TextStyle(
                                                color: Colors.white))),
                                        DataCell(Text(
                                            formatTimestamp(data['timestamp']),
                                            style: const TextStyle(
                                                color: Colors.white))),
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
                                  icon: const Icon(Icons.arrow_back,
                                      color: Colors.orange),
                                  onPressed: currentPage > 0
                                      ? () => setState(() => currentPage--)
                                      : null,
                                ),
                                Text(
                                  'Page ${currentPage + 1} of $totalPages',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.arrow_forward,
                                      color: Colors.orange),
                                  onPressed: currentPage < totalPages - 1
                                      ? () => setState(() => currentPage++)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        );
                      }

                      // 📱 Small screens (list layout)
                      return ListView.builder(
                        itemCount: paginatedDocs.length,
                        itemBuilder: (context, index) {
                          final doc = paginatedDocs[index];
                          final data = doc.data() as Map<String, dynamic>;

                          return Card(
                            color: Colors.grey[900],
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  infoRow('User ID', data['user_id']),
                                  infoRow('Transaction ID', data['transactionId']),
                                  infoRow('Amount', data['amount']?.toString()),
                                  infoRow('Fee', data['fee']?.toString()),
                                  infoRow('Total', data['total']?.toString()),
                                  infoRow('Timestamp',
                                      formatTimestamp(data['timestamp'])),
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
