import 'package:open_url/open_url.dart';import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KYCSubmissionsPage extends StatefulWidget {
  const KYCSubmissionsPage({super.key});

  @override
  State<KYCSubmissionsPage> createState() => _KYCSubmissionsPageState();
}

class _KYCSubmissionsPageState extends State<KYCSubmissionsPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  String searchStatus = '';
  int itemsPerPage = 10;
  int currentPage = 0;

  final TextEditingController timestampSearchController = TextEditingController();
  String timestampSearch = '';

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
          Text('$label: ', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
          Expanded(child: Text(value ?? '-', style: const TextStyle(color: Colors.white))),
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
        title: const Text('KYC Submissions', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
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
                    controller: timestampSearchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search by Timestamp',
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.grey[800],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search, color: Colors.orange),
                        onPressed: () {
                          setState(() {
                            timestampSearch = timestampSearchController.text.trim();
                            currentPage = 0;
                          });
                        },
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        timestampSearch = value.trim();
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
                stream: firestore.collection('kyc_submissions').orderBy('timestamp', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: Colors.white)));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: Colors.orange));
                  }

                  List<QueryDocumentSnapshot> docs = snapshot.data!.docs;

                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final status = (data['kycstatus'] ?? '').toString().toLowerCase();
                    final timestamp = formatTimestamp(data['timestamp']);
                    final matchesStatus = searchStatus.isEmpty || status == searchStatus;
                    final matchesTimestamp = timestampSearch.isEmpty || timestamp.contains(timestampSearch);
                    return matchesStatus && matchesTimestamp;
                  }).toList();

                  if (docs.isEmpty) {
                    return const Center(child: Text('No KYC Submissions Found', style: TextStyle(color: Colors.white)));
                  }

                  final totalPages = (docs.length / itemsPerPage).ceil();
                  final paginatedDocs = docs.skip(currentPage * itemsPerPage).take(itemsPerPage).toList();

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth > 800) {
                        return Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: MaterialStateProperty.all(Colors.orange.withOpacity(0.9)),
                                  dataRowColor: MaterialStateProperty.all(Colors.grey[900]),
                                  columns: const [
                                    DataColumn(label: Text('User ID', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Front ID', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Back ID', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Selfie Video', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Timestamp', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Status', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Actions', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                  ],
                                  rows: paginatedDocs.map((doc) {
                                    final data = doc.data() as Map<String, dynamic>;
                                    final status = (data['kycstatus'] ?? 'pending').toString().toLowerCase();
                                    final isPending = status == 'pending';
                                    return DataRow(cells: [
DataCell(
  PopupMenuButton<String>(
    icon: const Icon(Icons.more_vert, color: Colors.orange),
    onSelected: (value) async {
      await firestore.collection('kyc_submissions').doc(doc.id).update({
        'kycstatus': value,
      });

      await firestore.collection('users').doc(data['user_id']).update({
        'kycstatus': value,
      });
    },
    itemBuilder: (context) => const [
      PopupMenuItem(value: 'approved', child: Text('Approve')),
      PopupMenuItem(value: 'rejected', child: Text('Reject')),
      PopupMenuItem(value: 'pending', child: Text('Set Pending')),
    ],
  ),
),

                                      DataCell(
                                        GestureDetector(
                                          onTap: () => openUrl(data['frontDocumentUrl']),
                                          child: const Icon(Icons.image, color: Colors.orange),
                                        ),
                                      ),
                                      DataCell(
                                        GestureDetector(
                                          onTap: () => openUrl(data['backDocumentUrl']),
                                          child: const Icon(Icons.image, color: Colors.orange),
                                        ),
                                      ),
                                      DataCell(
                                        GestureDetector(
                                          onTap: () => openUrl(data['selfieVideoUrl']),
                                          child: const Icon(Icons.videocam, color: Colors.orange),
                                        ),
                                      ),
                                      DataCell(Text(formatTimestamp(data['timestamp']), style: const TextStyle(color: Colors.white))),
                                      DataCell(
                                        Text(
                                          status.toUpperCase(),
                                          style: TextStyle(
                                            color: status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        isPending
                                            ? PopupMenuButton<String>(
                                                icon: const Icon(Icons.more_vert, color: Colors.orange),
                                                onSelected: (value) async {
                                                  if (value == 'approve' || value == 'reject') {
                                                    await firestore.collection('kyc_submissions').doc(doc.id).update({
                                                      'kycstatus': value == 'approve' ? 'approved' : 'rejected',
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

                                     DataCell(
  IconButton(
    icon: const Icon(Icons.delete, color: Colors.red),
    
     onPressed: () {
  final userId = data['user_id'] ?? 'Unknown';

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text(
        "Confirm Delete",
        style: TextStyle(color: Colors.white),
      ),
      content: Text(
        "Are you sure you want to delete the KYC submission for:\n\n$userId ?",
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            "Cancel",
            style: TextStyle(color: Colors.grey),
          ),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);

            await firestore
                .collection('users')
                .doc(userId)
                .update({'kycstatus': 'pending'});

            await firestore
                .collection('kyc_submissions')
                .doc(doc.id)
                .delete();
          },
          child: const Text(
            "Delete",
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    ),
  );
},

    
  ),
),


                                    ]);
                                  }).toList(),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(icon: const Icon(Icons.arrow_back, color: Colors.orange), onPressed: currentPage > 0 ? () => setState(() => currentPage--) : null),
                                Text('Page ${currentPage + 1} of $totalPages', style: const TextStyle(color: Colors.white)),
                                IconButton(icon: const Icon(Icons.arrow_forward, color: Colors.orange), onPressed: currentPage < totalPages - 1 ? () => setState(() => currentPage++) : null),
                              ],
                            ),
                          ],
                        );
                      }

                      return ListView.builder(
                        itemCount: paginatedDocs.length,
                        itemBuilder: (context, index) {
                          final doc = paginatedDocs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final status = (data['kycstatus'] ?? 'pending').toString().toLowerCase();
                          // ignore: unused_local_variable
                          final isPending = status == 'pending';

                          return Card(
                            color: Colors.grey[900],
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      'User ID: ',
      style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
    ),
    Expanded( // 👈 This makes the text wrap automatically
      child: GestureDetector(
        onTap: () {
          Clipboard.setData(ClipboardData(text: data['user_id'] ?? ''));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User ID copied'), backgroundColor: Colors.orange),
          );
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Text(
            data['user_id'] ?? '-',
            style: const TextStyle(
              color: Colors.white,
              decoration: TextDecoration.underline,
              overflow: TextOverflow.visible, // 👈 ensure wrapping instead of ellipsis
            ),
            softWrap: true, // 👈 wrap long text
          ),
        ),
      ),
    ),
  ],
),

                                  Row(
                                    children: [
                                      const Text('Front ID: ', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                      IconButton(icon: const Icon(Icons.image, color: Colors.orange), onPressed: () => openUrl(data['frontDocumentUrl'])),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Text('Back ID: ', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                      IconButton(icon: const Icon(Icons.image, color: Colors.orange), onPressed: () => openUrl(data['backDocumentUrl'])),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Text('Selfie Video: ', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                      IconButton(icon: const Icon(Icons.videocam, color: Colors.orange), onPressed: () => openUrl(data['selfieVideoUrl'])),
                                    ],
                                  ),
                                  infoRow('Timestamp', formatTimestamp(data['timestamp'])),
                                  Row(
  children: [
    const Text(
      'Status: ',
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
    Text(
      status.toUpperCase(),
      style: TextStyle(
        color: status == 'approved'
            ? Colors.green
            : status == 'rejected'
                ? Colors.red
                : Colors.orange,
        fontWeight: FontWeight.bold,
      ),
    ),
    const Spacer(),

    // 🔹 STATUS MENU
    PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.orange),
      onSelected: (value) async {
        await firestore.collection('kyc_submissions').doc(doc.id).update({
          'kycstatus': value,
        });

        await firestore.collection('users').doc(data['user_id']).update({
          'kycstatus': value,
        });
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'approved', child: Text('Approve')),
        PopupMenuItem(value: 'rejected', child: Text('Reject')),
        PopupMenuItem(value: 'pending', child: Text('Set Pending')),
      ],
    ),

    // 🔹 DELETE BUTTON (NEW)
   IconButton(
  icon: const Icon(Icons.delete, color: Colors.red),
  onPressed: () {   // ✅ onPressed belongs HERE
    final userId = data['user_id'] ?? 'Unknown';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Confirm Delete",
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          "Are you sure you want to delete the KYC submission for:\n\n$userId ?",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              await firestore
                  .collection('users')
                  .doc(userId)
                  .update({'kycstatus': 'pending'});

              await firestore
                  .collection('kyc_submissions')
                  .doc(doc.id)
                  .delete();
            },
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  },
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

// showDialog