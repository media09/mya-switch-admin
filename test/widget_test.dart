import 'package:flutter_test/flutter_test.dart';
import 'package:admin_switch/models/admin_operation_policy.dart';

void main() {
  group('Admin operation policy', () {
    test('wallet top-ups are automatic and never require Admin approval', () {
      expect(AdminOperationPolicy.isAutomaticTopUp('fund_transactions'), isTrue);
      expect(AdminOperationPolicy.isAutomaticTopUp('paypal_wallet_topups'), isTrue);
      expect(AdminOperationPolicy.requiresAdminApproval('fund_transactions'), isFalse);
      expect(AdminOperationPolicy.requiresAdminApproval('paypal_wallet_topups'), isFalse);
    });

    test('manual review queues require administrator approval', () {
      for (final collection in [
        'kyc_submissions',
        'mtn_payments',
        'west_union',
        'withdrawals',
        'bank_accounts',
      ]) {
        expect(AdminOperationPolicy.requiresAdminApproval(collection), isTrue);
      }
    });

    test('only Verto transactions enter the international transfer review queue', () {
      expect(AdminOperationPolicy.requiresAdminApproval('transactions', operationType: 'verto'), isTrue);
      expect(AdminOperationPolicy.requiresAdminApproval('transactions', operationType: 'other'), isFalse);
    });

    test('legacy or unrelated collections are not approved by this workflow', () {
      expect(AdminOperationPolicy.requiresAdminApproval('momo'), isFalse);
      expect(AdminOperationPolicy.requiresAdminApproval('buy_unit'), isFalse);
    });
  });
}
