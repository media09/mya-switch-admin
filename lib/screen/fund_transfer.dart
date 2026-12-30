import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class fundTransfer extends StatefulWidget {
  const fundTransfer({super.key});

  @override
  State<fundTransfer> createState() => _fundTransferState();
}

class _fundTransferState extends State<fundTransfer> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
 // List<QueryDocumentSnapshot> docs = snapshot.data!.docs;
  String searchStatus = '';
  int itemsPerPage = 10;
  int currentPage = 0;

  final TextEditingController beneficiarySearchController =
      TextEditingController();

  String beneficiarySearch = '';
  Map<String, Map<String, dynamic>> usersCache = {};

  String formatTimestamp(Timestamp? ts) {
    if (ts == null) return '-';

    final date = ts.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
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
          'Transactions',
          style: TextStyle(color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  'Filter by Status:',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(width: 8),

                /// STATUS FILTER
                DropdownButton<String>(
                  value: searchStatus.isEmpty ? null : searchStatus,
                  hint: const Text(
                    'All',
                    style: TextStyle(color: Colors.white),
                  ),
                  dropdownColor: Colors.black,
                  style: const TextStyle(color: Colors.white),
                  items:
                      ['success', 'pending', 'failed']
                          .map(
                            (status) => DropdownMenuItem(
                              value: status,
                              child: Text(status.toUpperCase()),
                            ),
                          )
                          .toList(),
                  onChanged: (value) {
                    setState(() {
                      searchStatus = value ?? '';
                      currentPage = 0;
                    });
                  },
                ),

                const SizedBox(width: 24),

                /// SEARCH FIELD
                Expanded(
                  child: TextField(
                    controller: beneficiarySearchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search by Beneficiary Name or Transaction ID',
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.grey[850],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search, color: Colors.orange),
                        onPressed: () {
                          setState(() {
                            beneficiarySearch =
                                beneficiarySearchController.text
                                    .trim()
                                    .toLowerCase();

                            currentPage = 0;
                          });
                        },
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        beneficiarySearch = value.trim().toLowerCase();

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
                stream:
                    firestore
                        .collection('transactions')
                        .orderBy('timestamp', descending: true)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snapshot.error}',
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

                  /// LOAD USERS DATA
for (var doc in docs) {
  final data = doc.data() as Map<String, dynamic>;

  final userId = data['user_id'];

  if (userId != null && usersCache[userId] == null) {
    firestore.collection('users').doc(userId).get().then((userDoc) {
      if (userDoc.exists) {
        usersCache[userId] =
            userDoc.data() as Map<String, dynamic>;

        if (mounted) {
          setState(() {});
        }
      }
    });
  }
}

                  /// FILTERING
                  docs =
                      docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;

                        final recipient =
                            data['recipient_details']
                                as Map<String, dynamic>? ??
                            {};

                        final beneficiaryName =
                            (recipient['Beneficiary Name'] ?? '')
                                .toString()
                                .toLowerCase();

                        final status =
                            (data['status'] ?? '').toString().toLowerCase();

                        final docId = doc.id.toLowerCase();

                        final matchesStatus =
                            searchStatus.isEmpty || status == searchStatus;

                        final matchesSearch =
                            beneficiarySearch.isEmpty ||
                            beneficiaryName.contains(beneficiarySearch) ||
                            docId.contains(beneficiarySearch);

                        return matchesStatus && matchesSearch;
                      }).toList();

                  final totalPages = (docs.length / itemsPerPage).ceil();

                  final paginatedDocs =
                      docs
                          .skip(currentPage * itemsPerPage)
                          .take(itemsPerPage)
                          .toList();

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      /// DESKTOP TABLE
                      if (constraints.maxWidth > 800) {
                        return Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: MaterialStateProperty.all(
                                    Colors.orange,
                                  ),
                                  dataRowColor: MaterialStateProperty.all(
                                    Colors.grey[900],
                                  ),
                                  columns: const [
                                   DataColumn(
  label: Text(
    'Transaction ID',
    style: TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
),

DataColumn(
  label: Text(
    'Sender Name',
    style: TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
),

DataColumn(
  label: Text(
    'Sender Email',
    style: TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
),

DataColumn(
  label: Text(
    'Sender Phone',
    style: TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
),
                                    DataColumn(
                                      label: Text(
                                        'Beneficiary',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Bank',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Account',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Country',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Send Amount',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Receive Amount',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Fee',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Currency',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Payout',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Timestamp',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Status',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
  label: Text(
    'Actions',
    style: TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
),
                                  ],
                                  rows:
                                      paginatedDocs.map((doc) {
                                        final data =
                                            doc.data() as Map<String, dynamic>;
                                            final userId = data['user_id'];

final userData = usersCache[userId] ?? {};

final senderName = userData['fullName'] ?? '-';

final senderEmail = userData['email'] ?? '-';

final senderPhone = userData['phone'] ?? '-';

                                        final recipient =
                                            data['recipient_details']
                                                as Map<String, dynamic>? ??
                                            {};

                                        final status =
                                            (data['status'] ?? 'pending')
                                                .toString()
                                                .toLowerCase();

                                        return DataRow(
                                          cells: [
                                            DataCell(
                                              Text(
                                                doc.id,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
  Text(
    senderName,
    style: const TextStyle(
      color: Colors.white,
    ),
  ),
),

DataCell(
  Text(
    senderEmail,
    style: const TextStyle(
      color: Colors.white,
    ),
  ),
),

DataCell(
  Text(
    senderPhone,
    style: const TextStyle(
      color: Colors.white,
    ),
  ),
),

                                            DataCell(
                                              Text(
                                                recipient['Beneficiary Name'] ??
                                                    '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                recipient['Bank Name'] ?? '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                recipient['Account Number'] ??
                                                    '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['country'] ?? '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['send_amount']
                                                        ?.toString() ??
                                                    '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['receive_amount']
                                                        ?.toString() ??
                                                    '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['fee']?.toString() ?? '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['receive_currency'] ?? '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                data['payout_method'] ?? '-',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                formatTimestamp(
                                                  data['timestamp'],
                                                ),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),

                                            DataCell(
                                              Text(
                                                status.toUpperCase(),
                                                style: TextStyle(
                                                  color:
                                                      status == 'success'
                                                          ? Colors.green
                                                          : status == 'failed'
                                                          ? Colors.red
                                                          : Colors.orange,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),

                                            DataCell(
  PopupMenuButton<String>(
    icon: const Icon(
      Icons.more_vert,
      color: Colors.orange,
    ),
    onSelected: (value) async {
      await firestore
          .collection('transactions')
          .doc(doc.id)
          .update({
        'status': value,
      });
    },
    itemBuilder: (context) => const [
      PopupMenuItem(
        value: 'success',
        child: Text('SUCCESS'),
      ),
      PopupMenuItem(
        value: 'pending',
        child: Text('PENDING'),
      ),
      PopupMenuItem(
        value: 'failed',
        child: Text('FAILED'),
      ),
    ],
  ),
),
                                          ],
                                        );
                                      }).toList(),
                                ),
                              ),
                            ),

                            /// PAGINATION
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.orange,
                                  ),
                                  onPressed:
                                      currentPage > 0
                                          ? () {
                                            setState(() {
                                              currentPage--;
                                            });
                                          }
                                          : null,
                                ),
                                Text(
                                  'Page ${currentPage + 1} of $totalPages',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.arrow_forward,
                                    color: Colors.orange,
                                  ),
                                  onPressed:
                                      currentPage < totalPages - 1
                                          ? () {
                                            setState(() {
                                              currentPage++;
                                            });
                                          }
                                          : null,
                                ),
                              ],
                            ),
                          ],
                        );
                      }

                      /// MOBILE VIEW
                      return ListView.builder(
                        itemCount: paginatedDocs.length,
                        itemBuilder: (context, index) {
                          final doc = paginatedDocs[index];

                          final data = doc.data() as Map<String, dynamic>;

                          final userId = data['user_id'];

final userData = usersCache[userId] ?? {};

final senderName = userData['fullName'] ?? '-';

final senderEmail = userData['email'] ?? '-';

final senderPhone = userData['phone'] ?? '-';

                          final recipient =
                              data['recipient_details']
                                  as Map<String, dynamic>? ??
                              {};

                          final status =
                              (data['status'] ?? 'pending')
                                  .toString()
                                  .toLowerCase();

                          return Card(
                            color: Colors.grey[900],
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  infoRow('Transaction ID', doc.id),
                                  infoRow('Sender Name', senderName),
infoRow('Sender Email', senderEmail),
infoRow('Sender Phone', senderPhone),
                                  infoRow(
                                    'Beneficiary',
                                    recipient['Beneficiary Name'],
                                  ),
                                  infoRow('Bank Name', recipient['Bank Name']),
                                  infoRow(
                                    'Account Number',
                                    recipient['Account Number'],
                                  ),
                                  infoRow('Country', data['country']),
                                  infoRow(
                                    'Send Amount',
                                    data['send_amount']?.toString(),
                                  ),
                                  infoRow(
                                    'Receive Amount',
                                    data['receive_amount']?.toString(),
                                  ),
                                  infoRow('Fee', data['fee']?.toString()),
                                  infoRow(
                                    'Receive Currency',
                                    data['receive_currency'],
                                  ),
                                  infoRow(
                                    'Payout Method',
                                    data['payout_method'],
                                  ),
                                  infoRow(
                                    'Timestamp',
                                    formatTimestamp(data['timestamp']),
                                  ),

                                  Row(
                                    children: [
                                      const Text(
                                        'Status: ',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color:
                                              status == 'success'
                                                  ? Colors.green
                                                  : status == 'failed'
                                                  ? Colors.red
                                                  : Colors.orange,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Spacer(),

PopupMenuButton<String>(
  icon: const Icon(
    Icons.more_vert,
    color: Colors.orange,
  ),
  onSelected: (value) async {
    await firestore
        .collection('transactions')
        .doc(doc.id)
        .update({
      'status': value,
    });
  },
  itemBuilder: (context) => const [
    PopupMenuItem(
      value: 'success',
      child: Text('SUCCESS'),
    ),
    PopupMenuItem(
      value: 'pending',
      child: Text('PENDING'),
    ),
    PopupMenuItem(
      value: 'failed',
      child: Text('FAILED'),
    ),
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
//  doc.data() as Map<String, dynamic>;