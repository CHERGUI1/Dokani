part of 'billing_bloc.dart';

abstract class BillingEvent extends Equatable {
  const BillingEvent();
  @override
  List<Object?> get props => [];
}

class ScanBarcodeEvent extends BillingEvent {
  final String barcode;
  const ScanBarcodeEvent(this.barcode);
  @override
  List<Object?> get props => [barcode];
}

class AddProductToCartEvent extends BillingEvent {
  final Product product;
  final double quantity;

  const AddProductToCartEvent(this.product, {this.quantity = 1.0});

  @override
  List<Object?> get props => [product, quantity];
}

class AddQuickAmountSaleEvent extends BillingEvent {
  final String label;
  final double amount;

  const AddQuickAmountSaleEvent({
    required this.label,
    required this.amount,
  });

  @override
  List<Object?> get props => [label, amount];
}

class RemoveProductFromCartEvent extends BillingEvent {
  final String productId;
  const RemoveProductFromCartEvent(this.productId);
  @override
  List<Object?> get props => [productId];
}

class UpdateQuantityEvent extends BillingEvent {
  final String productId;
  final double quantity;
  const UpdateQuantityEvent(this.productId, this.quantity);
  @override
  List<Object?> get props => [productId, quantity];
}

class ClearCartEvent extends BillingEvent {}

class ResetSaleStatusEvent extends BillingEvent {}

class ClearPendingWeightedProductEvent extends BillingEvent {}

class ConfirmSaleEvent extends BillingEvent {
  final bool withPrint;
  final double discountAmount;
  final double amountPaid;
  final String? creditCustomerId;
  final String? creditCustomerName;
  final String? creditNote;
  final String? shopName;
  final String? address1;
  final String? address2;
  final String? phone;
  final String? footer;
  final ReceiptLabels? receiptLabels;

  const ConfirmSaleEvent({
    this.withPrint = false,
    this.discountAmount = 0.0,
    this.amountPaid = 0.0,
    this.creditCustomerId,
    this.creditCustomerName,
    this.creditNote,
    this.shopName,
    this.address1,
    this.address2,
    this.phone,
    this.footer,
    this.receiptLabels,
  });

  @override
  List<Object?> get props => [
        withPrint,
        discountAmount,
        amountPaid,
        creditCustomerId,
        creditCustomerName,
        creditNote,
        shopName,
        address1,
        address2,
        phone,
        footer,
        receiptLabels,
      ];
}
