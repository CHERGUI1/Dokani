import 'package:equatable/equatable.dart';
import '../../domain/entities/credit_customer.dart';

enum CreditStatus { initial, loading, loaded, success, error }

class CreditState extends Equatable {
  final CreditStatus status;
  final List<CreditCustomer> customers;
  final List<CreditTransaction> transactions;
  final String? messageKey;
  final int messageVersion;

  const CreditState({
    this.status = CreditStatus.initial,
    this.customers = const [],
    this.transactions = const [],
    this.messageKey,
    this.messageVersion = 0,
  });

  double get totalOutstandingDebt =>
      customers.fold(0.0, (sum, c) => sum + c.balance);

  int get activeDebtorsCount =>
      customers.where((c) => c.balance > 0.001).length;

  double get todayPaymentsCollected {
    final now = DateTime.now();
    return transactions
        .where((tx) =>
            tx.isPayment &&
            tx.createdAt.year == now.year &&
            tx.createdAt.month == now.month &&
            tx.createdAt.day == now.day)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  List<CreditTransaction> transactionsFor(String customerId) {
    return transactions.where((tx) => tx.customerId == customerId).toList();
  }

  CreditState copyWith({
    CreditStatus? status,
    List<CreditCustomer>? customers,
    List<CreditTransaction>? transactions,
    String? messageKey,
    bool clearMessage = false,
    int? messageVersion,
  }) {
    return CreditState(
      status: status ?? this.status,
      customers: customers ?? this.customers,
      transactions: transactions ?? this.transactions,
      messageKey: clearMessage ? null : (messageKey ?? this.messageKey),
      messageVersion: messageVersion ?? this.messageVersion,
    );
  }

  @override
  List<Object?> get props => [
        status,
        customers,
        transactions,
        messageKey,
        messageVersion,
      ];
}
