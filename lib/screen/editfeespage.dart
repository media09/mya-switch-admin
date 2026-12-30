import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditFeesPage extends StatefulWidget {
  const EditFeesPage({super.key});

  @override
  State<EditFeesPage> createState() => _EditFeesPageState();
}

class _EditFeesPageState extends State<EditFeesPage> {
  final TextEditingController fixedFeeController = TextEditingController();
  final TextEditingController accessUbaFeeController = TextEditingController();
  final TextEditingController westernUnionFeeController = TextEditingController();
  final TextEditingController fundlocalFeeController = TextEditingController();
  final TextEditingController momomFeeController = TextEditingController();
  final TextEditingController walletFeeController = TextEditingController();
  final TextEditingController moneyTransferFeeFeeController = TextEditingController();

  bool _isLoading = true;
  final String feeDocId = 'FiUJtTbIkhH9GFbMdssD'; // your fixed document ID

  @override
  void initState() {
    super.initState();
    _loadFees();
  }

Future<void> _loadFees() async {
  try {
    final docSnapshot = await FirebaseFirestore.instance.collection('fees').doc(feeDocId).get();

    if (docSnapshot.exists) {
      final data = docSnapshot.data();
      if (data != null) {
        setState(() {
          fixedFeeController.text = data['fixed']?.toString() ?? '';
          accessUbaFeeController.text = data['access_uba']?.toString() ?? '';
          westernUnionFeeController.text = data['western_union']?.toString() ?? '';

          fundlocalFeeController.text = data['fund_local']?.toString() ?? '';
          momomFeeController.text = data['momo_om']?.toString() ?? '';
          walletFeeController.text = data['wallet']?.toString() ?? '';
          moneyTransferFeeFeeController.text = data['money_transfer_fee']?.toString() ?? '';
        });
      } else {
        print("Document data is null");
      }
    } else {
      print("Document does not exist");
    }
  } catch (e) {
    print("Error loading fees: $e");
    _showSnackBar("Failed to load fees: $e", isError: true);
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}


  Future<void> _saveFees() async {
    final fixed = fixedFeeController.text.trim();
    final accessUba = accessUbaFeeController.text.trim();
    final westernUnion = westernUnionFeeController.text.trim();

    final fundlocal = fundlocalFeeController.text.trim();
    final momoom = momomFeeController.text.trim();
    final wallet = walletFeeController.text.trim();
    final moneyTransferFee = moneyTransferFeeFeeController.text.trim();

    try {
      await FirebaseFirestore.instance.collection('fees').doc(feeDocId).update({
        'fixed': fixed,
        'access_uba': accessUba,
        'western_union': westernUnion,
        
        'fund_local': fundlocal,
        'momo_om': momoom,
        'wallet': wallet,
        'money_transfer_fee': moneyTransferFee,

      });

      _showSnackBar("Fees updated successfully");
    } catch (e) {
      _showSnackBar("Error updating fees: $e", isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter amount',
            hintStyle: const TextStyle(color: Colors.white54),
            filled: true,
            fillColor: Colors.grey[900],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text('Edit Transaction Fees', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInput("Fixed Fee (XAF)", fixedFeeController),
                  _buildInput("Access UBA Fee (%)", accessUbaFeeController),
                  _buildInput("Western Union Fee (%)", westernUnionFeeController),

                  _buildInput("Widrawal Fee (%)", fundlocalFeeController),
                  _buildInput("MTN And Orange Fee (%)", momomFeeController),
                  _buildInput("Recharging Wallet Fee (%)", walletFeeController),

                  _buildInput("Money Transfer Fee (%)", moneyTransferFeeFeeController),

                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _saveFees,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text("Save", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
    );
  }
}
