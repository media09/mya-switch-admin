import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/alert_manager.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  int totalUsers = 0;
  int totalKYCSubmitted = 0;
  int totalKYCApproved = 0;
  List<Map<String, dynamic>> allTransactions = [];
  List<Map<String, dynamic>> filteredTransactions = [];

  String selectedSource = '';
  String searchTransactionId = '';
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    final usersSnapshot = await firestore.collection('users').get();
    final kycSnapshot = await firestore.collection('kyc_submissions').get();

    final kycApprovedCount = kycSnapshot.docs.where((doc) =>
        (doc.data()['kycstatus'] ?? '').toString().toLowerCase() == 'approved').length;

    final mtn = await firestore.collection('mtn_payments').get();
    final momo = await firestore.collection('momo').get();
    final om = await firestore.collection('om').get();
    final camtel = await firestore.collection('camtel').get();
    final fund = await firestore.collection('fund_transactions').get();

    List<Map<String, dynamic>> transactions = [];
    for (final doc in [...mtn.docs, ...momo.docs, ...camtel.docs, ...fund.docs, ...om.docs]) {
      final data = doc.data();
      data['source'] = doc.reference.parent.id;
      transactions.add(data);
    }

    transactions.sort((a, b) {
      final aTimestamp = a['timestamp'] as Timestamp?;
      final bTimestamp = b['timestamp'] as Timestamp?;
      return (bTimestamp?.toDate().millisecondsSinceEpoch ?? 0)
          .compareTo(aTimestamp?.toDate().millisecondsSinceEpoch ?? 0);
    });

    setState(() {
      totalUsers = usersSnapshot.size;
      totalKYCSubmitted = kycSnapshot.size;
      totalKYCApproved = kycApprovedCount;
      allTransactions = transactions;
      filteredTransactions = transactions;
    });
  }

  void filterTransactions() {
    setState(() {
      filteredTransactions = allTransactions.where((txn) {
        final matchesSource = selectedSource.isEmpty || txn['source'] == selectedSource;
        final matchesId = searchTransactionId.isEmpty ||
            (txn['transactionId'] ?? '').toString().toLowerCase().contains(searchTransactionId);
        return matchesSource && matchesId;
      }).toList();
    });
  }

  Widget buildInfoCard(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color.withOpacity(0.7), color]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 32, color: Colors.white),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                value.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String formatTimestamp(Timestamp? ts) {
    if (ts == null) return '-';
    final date = ts.toDate();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text('Super Admin Dashboard', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: AlertBell(),
          ),
        ],
      ),
      body: LayoutBuilder(
  builder: (context, constraints) {
    final isWide = constraints.maxWidth > 800;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: isWide ? constraints.maxWidth / 3 - 24 : double.infinity,
                      child: buildInfoCard('Total Users', totalUsers, Icons.person, Colors.blue),
                    ),
                    SizedBox(
                      width: isWide ? constraints.maxWidth / 3 - 24 : double.infinity,
                      child: buildInfoCard('KYC Submitted', totalKYCSubmitted, Icons.upload_file, Colors.orange),
                    ),
                    SizedBox(
                      width: isWide ? constraints.maxWidth / 3 - 24 : double.infinity,
                      child: buildInfoCard('KYC Approved', totalKYCApproved, Icons.verified_user, Colors.green),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'All Transactions',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: selectedSource.isEmpty ? null : selectedSource,
                      hint: const Text('All Collections', style: TextStyle(color: Colors.white)),
                      dropdownColor: Colors.black,
                      style: const TextStyle(color: Colors.white),
                      items: ['momo', 'camtel', 'fund_transactions', 'om']
                          .map((source) => DropdownMenuItem(
                                value: source,
                                child: Text(source),
                              ))
                          .toList(),
                      onChanged: (value) {
                        selectedSource = value ?? '';
                        filterTransactions();
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        onChanged: (value) {
                          searchTransactionId = value.trim().toLowerCase();
                          filterTransactions();
                        },
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search by Transaction ID',
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: Colors.grey[800],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: const Icon(Icons.search, color: Colors.orange),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container( 
  height: MediaQuery.of(context).size.height * 0.5, // or adjust as needed
  child: filteredTransactions.isEmpty
      ? Center(
          child: Text(
            'No Transaction Found',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        )
      : ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredTransactions.length,
          itemBuilder: (context, index) {
            final txn = filteredTransactions[index];
            return Card(
              color: Colors.grey[900],
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Source: ${txn['source']}', style: const TextStyle(color: Colors.white70)),
                    Text('Phone: ${txn['phone'] ?? '-'}', style: const TextStyle(color: Colors.white)),
                    Text('Amount: ${txn['amount'] ?? '-'} XAF', style: const TextStyle(color: Colors.white)),
                    Text('Transaction ID: ${txn['transactionId'] ?? '-'}', style: const TextStyle(color: Colors.white)),
                    Text('Status: ${(txn['status'] ?? '-').toString().toUpperCase()}', style: const TextStyle(color: Colors.white)),
                    Text('Timestamp: ${formatTimestamp(txn['timestamp'])}', style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            );
          },
        ),
)

              ],
            ),
          );
        },
      ),
    );
  }
}
