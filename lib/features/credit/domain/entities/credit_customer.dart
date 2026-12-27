import 'package:equatable/equatable.dart';

class CreditTransactionType {
  static const String debt = 'debt';
  static const String payment = 'payment';
}

class CreditTransaction extends Equatable {
  final String id;
  final String customerId;
  final String type; // 'debt' or 'payment'
  final double amount;
  final String note;
  final String? saleId;
  final int? invoiceNumber;
  final DateTime createdAt;

  const CreditTransaction({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    this.note = '',
    this.saleId,
    this.invoiceNumber,
    required this.createdAt,
  });

  bool get isDebt => type == CreditTransactionType.debt;
  bool get isPayment => type == CreditTransactionType.payment;

  @override
  List<Object?> get props => [
        id,
        customerId,
        type,
        amount,
        note,
        saleId,
        invoiceNumber,
        createdAt,
      ];
}

class CreditCustomer extends Equatable {
  final String id;
  final String name;
  final String phone;
  final double balance;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CreditCustomer({
    required this.id,
    required this.name,
    this.phone = '',
    this.balance = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });

  CreditCustomer copyWith({
    String? id,
    String? name,
    String? phone,
    double? balance,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CreditCustomer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, name, phone, balance, createdAt, updatedAt];
}
