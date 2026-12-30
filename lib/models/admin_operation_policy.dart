class AdminOperationPolicy {
  static const automaticTopUpCollections = <String>{
    'fund_transactions',
    'paypal_wallet_topups',
  };

  static const approvalCollections = <String>{
    'kyc_submissions',
    'mtn_payments',
    'west_union',
    'transactions',
    'withdrawals',
    'bank_accounts',
  };

  static bool isAutomaticTopUp(String collection) =>
      automaticTopUpCollections.contains(collection);

  static bool requiresAdminApproval(
    String collection, {
    String? operationType,
  }) {
    if (collection == 'transactions') return operationType == 'verto';
    return approvalCollections.contains(collection);
  }
}
