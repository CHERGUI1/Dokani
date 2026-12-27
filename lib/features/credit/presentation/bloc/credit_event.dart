import 'package:equatable/equatable.dart';
import '../../domain/entities/credit_customer.dart';

abstract class CreditEvent extends Equatable {
  const CreditEvent();

  @override
  List<Object?> get props => [];
}

class LoadCreditsEvent extends CreditEvent {}

class AddCreditCustomerEvent extends CreditEvent {
  final String name;
  final String phone;

  const AddCreditCustomerEvent({required this.name, this.phone = ''});

  @override
  List<Object?> get props => [name, phone];
}

class UpdateCreditCustomerEvent extends CreditEvent {
  final CreditCustomer customer;

  const UpdateCreditCustomerEvent(this.customer);

  @override
  List<Object?> get props => [customer];
}

class DeleteCreditCustomerEvent extends CreditEvent {
  final String customerId;

  const DeleteCreditCustomerEvent(this.customerId);

  @override
  List<Object?> get props => [customerId];
}

class RecordDebtEvent extends CreditEvent {
  final String customerId;
  final double amount;
  final String note;
  final String? saleId;
  final int? invoiceNumber;

  const RecordDebtEvent({
    required this.customerId,
    required this.amount,
    this.note = '',
    this.saleId,
    this.invoiceNumber,
  });

  @override
  List<Object?> get props => [customerId, amount, note, saleId, invoiceNumber];
}

class RecordPaymentEvent extends CreditEvent {
  final String customerId;
  final double amount;
  final String note;

  const RecordPaymentEvent({
    required this.customerId,
    required this.amount,
    this.note = '',
  });

  @override
  List<Object?> get props => [customerId, amount, note];
}
