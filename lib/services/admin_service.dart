import 'package:cloud_functions/cloud_functions.dart';

class AdminService {
  AdminService._();

  static final AdminService instance = AdminService._();
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'us-central1');

  Future<void> reviewKyc({
    required String submissionId,
    required String decision,
    String reason = '',
  }) async {
    await _functions.httpsCallable('adminReviewKyc').call({
      'submissionId': submissionId,
      'decision': decision,
      'reason': reason,
    });
  }

  Future<void> reviewBankAccount({
    required String userId,
    required String accountId,
    required String decision,
    String reason = '',
  }) async {
    await _functions.httpsCallable('adminReviewBankAccount').call({
      'userId': userId,
      'accountId': accountId,
      'decision': decision,
      'reason': reason,
    });
  }

  Future<void> reviewWalletFundRequest({
    required String collection,
    required String transactionId,
    required String status,
    String reason = '',
  }) async {
    await _functions.httpsCallable('adminProcessWalletFundRequest').call({
      'collection': collection,
      'transactionId': transactionId,
      'status': status,
      'reason': reason,
    });
  }

  Future<void> reviewWithdrawal({
    required String withdrawalId,
    required String status,
    String rejectionReason = '',
    String paymentReference = '',
  }) async {
    await _functions.httpsCallable('adminProcessWithdrawal').call({
      'withdrawalId': withdrawalId,
      'status': status,
      'rejectionReason': rejectionReason,
      'paymentReference': paymentReference,
    });
  }

  Future<void> reviewVerto({
    required String transactionId,
    required String status,
    String adminNote = '',
  }) async {
    await _functions.httpsCallable('adminUpdateVertoTransfer').call({
      'transactionId': transactionId,
      'status': status,
      'adminNote': adminNote,
    });
  }

  Future<void> reviewWesternUnionReceive({
    required String transactionId,
    required String decision,
    required String verificationReference,
    required String adminNote,
  }) async {
    await _functions.httpsCallable('adminVerifyWesternUnionReceive').call({
      'transactionId': transactionId,
      'decision': decision,
      'providerVerified': decision == 'approve',
      'verificationReference': verificationReference,
      'adminNote': adminNote,
    });
  }
}
