import 'package:equatable/equatable.dart';

class AuditEventType {
  static const String saleCash = 'sale_cash';
  static const String saleCredit = 'sale_credit';
  static const String saleCancelled = 'sale_cancelled';
  static const String creditPayment = 'credit_payment';
  static const String creditDebtManual = 'credit_debt_manual';
  static const String productAdded = 'product_added';
  static const String productUpdated = 'product_updated';
  static const String productDeleted = 'product_deleted';
}

class AuditLogEntry extends Equatable {
  final String id;
  final String type;
  final String title;
  final String details;
  final double amount;
  final String? referenceId;
  final int? invoiceNumber;
  final DateTime createdAt;

  const AuditLogEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.details,
    this.amount = 0.0,
    this.referenceId,
    this.invoiceNumber,
    required this.createdAt,
  });

  bool get isSaleCategory =>
      type == AuditEventType.saleCash ||
      type == AuditEventType.saleCredit ||
      type == AuditEventType.saleCancelled;

  bool get isCreditCategory =>
      type == AuditEventType.saleCredit ||
      type == AuditEventType.creditPayment ||
      type == AuditEventType.creditDebtManual;

  bool get isProductCategory =>
      type == AuditEventType.productAdded ||
      type == AuditEventType.productUpdated ||
      type == AuditEventType.productDeleted;

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        details,
        amount,
        referenceId,
        invoiceNumber,
        createdAt,
      ];
}
