import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AllUsersKYCStatusPage extends StatefulWidget {
  const AllUsersKYCStatusPage({super.key});

  @override
  State<AllUsersKYCStatusPage> createState() => _AllUsersKYCStatusPageState();
}

class _AllUsersKYCStatusPageState extends State<AllUsersKYCStatusPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  String user_idEmail = '';
  String searchStatus = '';
  int itemsPerPage = 10;
  int currentPage = 0;

  final TextEditingController emailController = TextEditingController();

  Future<List<Map<String, dynamic>>> fetchUsersWithKYC() async {
    final usersSnapshot = await firestore.collection('users').get();
    final kycSnapshot = await firestore.collection('kyc_submissions').get();

    final kycMap = {
      for (var doc in kycSnapshot.docs)
        (doc.data()['user_id'] ?? ''): doc.data()['kycstatus'] ?? 'pending'
    };

    return usersSnapshot.docs.map((doc) {
      final data = doc.data();
      final userId = doc.id;
      final email = data['email'] ?? '-';
      final fullname = data['fullName'] ?? '-';
      final status = kycMap[userId] ?? 'not submitted';
      return {
        'user_id': userId,
        'fullName': fullname,
        'email': email,
        'kycstatus': status,
      };
    }).toList();
  }

  Widget infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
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
        title: const Text('All Users & KYC Status', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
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
                  items: ['approved', 'rejected', 'pending', 'not submitted']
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
                    controller: emailController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search by User ID',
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
                        onPressed: () => setState(() {
                          user_idEmail = emailController.text.trim().toLowerCase();
                          currentPage = 0;
                        }),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        user_idEmail = value.trim().toLowerCase();
                        currentPage = 0;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: fetchUsersWithKYC(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: Colors.orange));
                  }

                  List<Map<String, dynamic>> users = snapshot.data!;

                  users = users.where((user) {
                    final user_id = user['user_id'].toString().toLowerCase();
                    final status = user['kycstatus'].toString().toLowerCase();
                    final matchesEmail = user_idEmail.isEmpty || user_id.contains(user_idEmail);
                    final matchesStatus = searchStatus.isEmpty || status == searchStatus;
                    return matchesEmail && matchesStatus;
                  }).toList();

                  final totalPages = (users.length / itemsPerPage).ceil();
                  final paginated = users.skip(currentPage * itemsPerPage).take(itemsPerPage).toList();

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
                                    DataColumn(label: Text('User Complete Name', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('Email', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                    DataColumn(label: Text('KYC Status', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                                  ],
                                  rows: paginated.map((user) {
                                    final status = user['kycstatus']?.toString().toLowerCase();
                                    return DataRow(cells: [
DataCell(
  GestureDetector(
    onTap: () {
      Clipboard.setData(ClipboardData(text: user['user_id']));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User ID copied'), backgroundColor: Colors.orange),
      );
    },
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Text(
        user['user_id'],
        style: const TextStyle(color: Colors.white, decoration: TextDecoration.underline),
      ),
    ),
  ),
),
                                      DataCell(Text(user['fullName'], style: const TextStyle(color: Colors.white))),
                                      DataCell(Text(user['email'], style: const TextStyle(color: Colors.white))),
                                      DataCell(Text(
                                        status?.toUpperCase() ?? '-',
                                        style: TextStyle(
                                          color: status == 'approved'
                                              ? Colors.green
                                              : status == 'rejected'
                                                  ? Colors.red
                                                  : status == 'pending'
                                                      ? Colors.orange
                                                      : Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )),
                                    ]);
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

                      // Small screens
                      return ListView.builder(
                        itemCount: paginated.length,
                        itemBuilder: (context, index) {
                          final user = paginated[index];
                          final status = user['kycstatus']?.toString().toLowerCase();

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
    const Text('User ID: ', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
    GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: user['user_id']));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User ID copied'), backgroundColor: Colors.orange),
        );
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Text(
          user['user_id'],
          style: const TextStyle(color: Colors.white, decoration: TextDecoration.underline),
        ),
      ),
    ),
  ],
),
                                  infoRow('User Complete Name', user['fullName']),
                                  infoRow('Email', user['email']),
                                  Row(
                                    children: [
                                      const Text('KYC Status: ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      Text(
                                        status?.toUpperCase() ?? '-',
                                        style: TextStyle(
                                          color: status == 'approved'
                                              ? Colors.green
                                              : status == 'rejected'
                                                  ? Colors.red
                                                  : status == 'pending'
                                                      ? Colors.orange
                                                      : Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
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
