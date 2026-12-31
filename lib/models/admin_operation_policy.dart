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

  /// Only wallet withdrawals paid out to a mobile-money number may be rejected
  /// from the Admin panel and trigger the wallet refund workflow.
  static bool isWalletToMobileWithdrawal(Map<String, dynamic> data) {
    final phone = (data['phone'] ??
            data['mobile_number'] ??
            data['mobileNumber'] ??
            data['recipient_phone'] ??
            '')
        .toString()
        .trim();
    final method = (data['method'] ??
            data['payment_method'] ??
            data['payout_method'] ??
            '')
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final isMobileMoneyMethod = method.contains('mtn') ||
        method.contains('orange') ||
        method.contains('mobilemoney') ||
        method == 'momo' ||
        method == 'om';
    return phone.isNotEmpty && isMobileMoneyMethod;
  }

  static bool requiresAdminApproval(
    String collection, {
    String? operationType,
  }) {
    if (collection == 'transactions') return operationType == 'verto';
    return approvalCollections.contains(collection);
  }
}
