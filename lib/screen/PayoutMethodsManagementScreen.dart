import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PayoutMethodsManagementScreen extends StatefulWidget {
  const PayoutMethodsManagementScreen({super.key});

  @override
  State<PayoutMethodsManagementScreen> createState() =>
      _PayoutMethodsManagementScreenState();
}

class _PayoutMethodsManagementScreenState
    extends State<PayoutMethodsManagementScreen>
    with TickerProviderStateMixin {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final List<String> allMethods = [
    'bank',
    'momo',
    'wallet',
    'crypto',
  ];

  final TextEditingController searchController = TextEditingController();

  String search = '';
  
  final TextEditingController exchangeRateController =
    TextEditingController();
    final TextEditingController countryNameController =
    TextEditingController();

final TextEditingController countryCodeController =
    TextEditingController();

final TextEditingController currencyController =
    TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),

      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        title: const Text(
          'Payout Methods Management',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      floatingActionButton: FloatingActionButton.extended(
  backgroundColor: Colors.orange,
  foregroundColor: Colors.black,

  icon: const Icon(Icons.add),

  label: const Text(
    'Add Country',
    style: TextStyle(
      fontWeight: FontWeight.bold,
    ),
  ),

  onPressed: () {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFF121212),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),

          child: Container(
            constraints: const BoxConstraints(
              maxWidth: 500,
            ),

            padding: const EdgeInsets.all(24),

            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,

                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Add New Country',

                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 28),

                  /// COUNTRY NAME
                  TextField(
                    controller:
                        countryNameController,

                    style: const TextStyle(
                      color: Colors.white,
                    ),

                    decoration: InputDecoration(
                      labelText: 'Country Name',

                      labelStyle:
                          const TextStyle(
                            color:
                                Colors.white70,
                          ),

                      filled: true,

                      fillColor:
                          Colors.grey[900],

                      border:
                          OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                  16,
                                ),
                            borderSide:
                                BorderSide.none,
                          ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// COUNTRY CODE
                  TextField(
                    controller:
                        countryCodeController,

                    textCapitalization:
                        TextCapitalization.characters,

                    style: const TextStyle(
                      color: Colors.white,
                    ),

                    decoration: InputDecoration(
                      labelText:
                          'Country Code (EX: CM)',

                      labelStyle:
                          const TextStyle(
                            color:
                                Colors.white70,
                          ),

                      filled: true,

                      fillColor:
                          Colors.grey[900],

                      border:
                          OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                  16,
                                ),
                            borderSide:
                                BorderSide.none,
                          ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// CURRENCY
                  TextField(
                    controller:
                        currencyController,

                    textCapitalization:
                        TextCapitalization.characters,

                    style: const TextStyle(
                      color: Colors.white,
                    ),

                    decoration: InputDecoration(
                      labelText:
                          'Currency (EX: XAF)',

                      labelStyle:
                          const TextStyle(
                            color:
                                Colors.white70,
                          ),

                      filled: true,

                      fillColor:
                          Colors.grey[900],

                      border:
                          OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                  16,
                                ),
                            borderSide:
                                BorderSide.none,
                          ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// EXCHANGE RATE
                  TextField(
                    controller:
                        exchangeRateController,

                    keyboardType:
                        const TextInputType.numberWithOptions(
                          decimal: true,
                        ),

                    style: const TextStyle(
                      color: Colors.white,
                    ),

                    decoration: InputDecoration(
                      labelText:
                          'Exchange Rate',

                      labelStyle:
                          const TextStyle(
                            color:
                                Colors.white70,
                          ),

                      filled: true,

                      fillColor:
                          Colors.grey[900],

                      border:
                          OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                  16,
                                ),
                            borderSide:
                                BorderSide.none,
                          ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  /// BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style:
                              OutlinedButton.styleFrom(
                                foregroundColor:
                                    Colors.white,

                                side:
                                    const BorderSide(
                                      color:
                                          Colors
                                              .white24,
                                    ),

                                padding:
                                    const EdgeInsets.symmetric(
                                      vertical:
                                          16,
                                    ),
                              ),

                          onPressed: () {
                            Navigator.pop(
                              context,
                            );
                          },

                          child: const Text(
                            'Cancel',
                          ),
                        ),
                      ),

                      const SizedBox(width: 16),

                      Expanded(
                        child: ElevatedButton(
                          style:
                              ElevatedButton.styleFrom(
                                backgroundColor:
                                    Colors.orange,

                                foregroundColor:
                                    Colors.black,

                                padding:
                                    const EdgeInsets.symmetric(
                                      vertical:
                                          16,
                                    ),

                                shape:
                                    RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(
                                            16,
                                          ),
                                    ),
                              ),

                          onPressed: () async {
                            final name =
                                countryNameController
                                    .text
                                    .trim();

                            final code =
                                countryCodeController
                                    .text
                                    .trim()
                                    .toUpperCase();

                            final currency =
                                currencyController
                                    .text
                                    .trim()
                                    .toUpperCase();

                            final exchangeRate =
                                double.tryParse(
                                  exchangeRateController
                                      .text
                                      .trim(),
                                );

                            if (name.isEmpty ||
                                code.isEmpty ||
                                currency.isEmpty ||
                                exchangeRate ==
                                    null) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Fill all fields correctly',
                                  ),
                                ),
                              );

                              return;
                            }

                            try {
                              /// CHECK COUNTRY
                              final existing =
                                  await firestore
                                      .collection(
                                        'countries',
                                      )
                                      .doc(code)
                                      .get();

                              if (existing.exists) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Country already exists',
                                    ),
                                  ),
                                );

                                return;
                              }

                              /// CREATE COUNTRY
                              await firestore
                                  .collection(
                                    'countries',
                                  )
                                  .doc(code)
                                  .set({
                                    'code': code,
                                    'name': name,
                                    'currency':
                                        currency,
                                    'is_active':
                                        true,
                                    'created_at':
                                        Timestamp.now(),
                                  });

                              /// CREATE PAYOUT CONFIG
                              await firestore
                                  .collection(
                                    'payout_methods',
                                  )
                                  .doc(code)
                                  .set({
                                    'active': true,
                                    'countryCode':
                                        code,
                                    'countryName':
                                        name,
                                    'currencies': [
                                      currency,
                                    ],
                                    'methods': [],
                                    'createdAt':
                                        Timestamp.now(),
                                  });

                              /// CREATE EXCHANGE RATE
                              await firestore
                                  .collection(
                                    'exchange_rates',
                                  )
                                  .doc(currency)
                                  .set({
                                    'currency':
                                        currency,
                                    'rate':
                                        exchangeRate,
                                    'is_active':
                                        true,
                                    'updated_at':
                                        Timestamp.now(),
                                  });

                              countryNameController
                                  .clear();

                              countryCodeController
                                  .clear();

                              currencyController
                                  .clear();

                              exchangeRateController
                                  .clear();

                              Navigator.pop(
                                context,
                              );

                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(
                                SnackBar(
                                  backgroundColor:
                                      Colors.green,

                                  content: Text(
                                    '$name added successfully',
                                  ),
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(
                                SnackBar(
                                  backgroundColor:
                                      Colors.red,

                                  content: Text(
                                    'Error: $e',
                                  ),
                                ),
                              );
                            }
                          },

                          child: const Text(
                            'Create Country',

                            style: TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
),

      body: Column(
        children: [
          /// SEARCH
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search country...',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.grey[900],
                prefixIcon: const Icon(
                  Icons.search,
                  color: Colors.orange,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  search = value.trim().toLowerCase();
                });
              },
            ),
          ),

          /// LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firestore.collection('countries').snapshots(),
              builder: (context, countrySnapshot) {
                if (countrySnapshot.hasError) {
                  return Center(
                    child: Text(
                      countrySnapshot.error.toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }

                if (!countrySnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Colors.orange,
                    ),
                  );
                }

                List<QueryDocumentSnapshot> countries =
                    countrySnapshot.data!.docs;

                countries = countries.where((doc) {
                  final data =
                      doc.data() as Map<String, dynamic>;

                  final countryName =
                      (data['name'] ?? '')
                          .toString()
                          .toLowerCase();

                  final code =
                      (data['code'] ?? '')
                          .toString()
                          .toLowerCase();

                  return countryName.contains(search) ||
                      code.contains(search);
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: countries.length,
                  itemBuilder: (context, index) {
                    final countryDoc = countries[index];

                    final countryData =
                        countryDoc.data() as Map<String, dynamic>;

                    final countryCode =
                        countryData['code'] ?? '';

                    final countryName =
                        countryData['name'] ?? '';

                    final isActive =
                        countryData['is_active'] ?? false;

                    final currency =
                        countryData['currency'] ?? '';

                    return FutureBuilder<DocumentSnapshot>(
                      future: firestore
                          .collection('payout_methods')
                          .doc(countryCode)
                          .get(),
                      builder: (context, payoutSnapshot) {
                        List methods = [];

                        if (payoutSnapshot.hasData &&
                            payoutSnapshot.data!.exists) {
                          final payoutData =
                              payoutSnapshot.data!.data()
                                  as Map<String, dynamic>;

                          methods =
                              payoutData['methods'] ?? [];
                        }

                        return AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 400),

                          curve: Curves.easeInOut,

                          margin:
                              const EdgeInsets.only(bottom: 18),

                          decoration: BoxDecoration(
                            color: Colors.grey[900],

                            borderRadius:
                                BorderRadius.circular(24),

                            border: Border.all(
                              color:
                                  isActive
                                      ? Colors.orange
                                      : Colors.red.withOpacity(
                                        0.4,
                                      ),
                              width: 1.2,
                            ),

                            boxShadow: [
                              BoxShadow(
                                color:
                                    Colors.orange.withOpacity(
                                      0.08,
                                    ),
                                blurRadius: 20,
                                spreadRadius: 1,
                              ),
                            ],
                          ),

                          child: Padding(
                            padding: const EdgeInsets.all(20),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                /// HEADER
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor:
                                          Colors.orange
                                              .withOpacity(0.15),

                                      child: Text(
                                        countryCode,
                                        style: const TextStyle(
                                          color: Colors.orange,
                                          fontWeight:
                                              FontWeight.bold,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 14),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,

                                        children: [
                                          Text(
                                            countryName,
                                            style:
                                                const TextStyle(
                                                  color:
                                                      Colors
                                                          .white,

                                                  fontSize: 18,

                                                  fontWeight:
                                                      FontWeight
                                                          .bold,
                                                ),
                                          ),

                                          const SizedBox(
                                            height: 4,
                                          ),

                                          Text(
                                            'Currency: $currency',
                                            style:
                                                const TextStyle(
                                                  color:
                                                      Colors
                                                          .white70,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    AnimatedContainer(
                                      duration:
                                          const Duration(
                                            milliseconds:
                                                300,
                                          ),

                                      padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),

                                      decoration: BoxDecoration(
                                        color:
                                            isActive
                                                ? Colors.green
                                                    .withOpacity(
                                                      0.15,
                                                    )
                                                : Colors.red
                                                    .withOpacity(
                                                      0.15,
                                                    ),

                                        borderRadius:
                                            BorderRadius.circular(
                                              14,
                                            ),
                                      ),

                                      child: Text(
                                        isActive
                                            ? 'ACTIVE'
                                            : 'INACTIVE',

                                        style: TextStyle(
                                          color:
                                              isActive
                                                  ? Colors.green
                                                  : Colors.red,

                                          fontWeight:
                                              FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),

                                /// COUNTRY TOGGLE
                                Container(
                                  padding:
                                      const EdgeInsets.all(16),

                                  decoration: BoxDecoration(
                                    color: Colors.black54,

                                    borderRadius:
                                        BorderRadius.circular(
                                          18,
                                        ),
                                  ),

                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.public,
                                        color: Colors.orange,
                                      ),

                                      const SizedBox(width: 12),

                                      const Expanded(
                                        child: Text(
                                          'Enable Country',

                                          style: TextStyle(
                                            color:
                                                Colors.white,

                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),
                                      ),

                                      Switch(
                                        value: isActive,

                                        activeColor:
                                            Colors.orange,

                                        onChanged: (
                                          value,
                                        ) async {
                                          await firestore
                                              .collection(
                                                'countries',
                                              )
                                              .doc(
                                                countryCode,
                                              )
                                              .update({
                                                'is_active':
                                                    value,
                                              });
                                        },
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 22),

                                /// METHODS TITLE
                                const Text(
                                  'Payout Methods',

                                  style: TextStyle(
                                    color: Colors.white,

                                    fontWeight:
                                        FontWeight.bold,

                                    fontSize: 16,
                                  ),
                                ),

                                const SizedBox(height: 14),

                                /// METHODS
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,

                                  children:
                                      allMethods.map((method) {
                                        final enabled =
                                            methods.contains(
                                              method,
                                            );

                                        return AnimatedContainer(
                                          duration:
                                              const Duration(
                                                milliseconds:
                                                    250,
                                              ),

                                          child: FilterChip(
                                            selected:
                                                enabled,

                                            label: Text(
                                              method
                                                  .toUpperCase(),

                                              style: TextStyle(
                                                color:
                                                    enabled
                                                        ? Colors
                                                            .black
                                                        : Colors
                                                            .white,
                                                fontWeight:
                                                    FontWeight
                                                        .bold,
                                              ),
                                            ),

                                            backgroundColor:
                                                Colors
                                                    .grey[850],

                                            selectedColor:
                                                Colors.orange,

                                            checkmarkColor:
                                                Colors.black,

                                            side: BorderSide(
                                              color:
                                                  enabled
                                                      ? Colors
                                                          .orange
                                                      : Colors
                                                          .white24,
                                            ),

                                            onSelected: (
                                              selected,
                                            ) async {
                                              final ref =
                                                  firestore
                                                      .collection(
                                                        'payout_methods',
                                                      )
                                                      .doc(
                                                        countryCode,
                                                      );

                                              if (selected) {
                                                await ref
                                                    .set({
                                                      'countryCode':
                                                          countryCode,

                                                      'countryName':
                                                          countryName,

                                                      'currencies':
                                                          [
                                                            currency,
                                                          ],

                                                      'active':
                                                          true,

                                                      'methods':
                                                          FieldValue.arrayUnion(
                                                            [
                                                              method,
                                                            ],
                                                          ),
                                                    },
                                                    SetOptions(
                                                      merge:
                                                          true,
                                                    ),
                                                  );
                                              } else {
                                                await ref
                                                    .update({
                                                      'methods':
                                                          FieldValue.arrayRemove(
                                                            [
                                                              method,
                                                            ],
                                                          ),
                                                    });
                                              }

                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  backgroundColor:
                                                      Colors
                                                          .black,

                                                  content: Text(
                                                    selected
                                                        ? '$method added to $countryName'
                                                        : '$method removed from $countryName',

                                                    style:
                                                        const TextStyle(
                                                          color:
                                                              Colors
                                                                  .white,
                                                        ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        );
                                      }).toList(),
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
    );
  }
}