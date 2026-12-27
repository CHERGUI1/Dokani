import 'package:equatable/equatable.dart';
import '../../../product/domain/entities/product.dart';

class SaleItem extends Equatable {
  final String productId;
  final String productName;
  final String barcode;
  final String unit;
  final double unitPrice;
  final double costPrice;
  final double quantity;
  final bool isQuickSale;

  const SaleItem({
    required this.productId,
    required this.productName,
    required this.barcode,
    this.unit = ProductUnit.piece,
    required this.unitPrice,
    this.costPrice = 0.0,
    required this.quantity,
    this.isQuickSale = false,
  });

  bool get isWeighted => unit == ProductUnit.kg;
  double get total => unitPrice * quantity;
  double get totalCost => costPrice * quantity;
  double get profit => total - totalCost;

  String formattedQuantity() {
    if (isWeighted) {
      if (quantity == quantity.roundToDouble()) {
        return '${quantity.toStringAsFixed(0)} kg';
      }
      final trimmed =
          quantity.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
      return '$trimmed kg';
    }
    return quantity.round().toString();
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        barcode,
        unit,
        unitPrice,
        costPrice,
        quantity,
        isQuickSale,
      ];
}

class Sale extends Equatable {
  final String id;
  final int invoiceNumber;
  final DateTime createdAt;
  final List<SaleItem> items;
  final double totalAmount;
  final double totalCost;
  final double discountAmount;
  final double amountPaid;
  final double changeGiven;
  final bool isCancelled;
  final bool isCreditSale;
  final String customerName;
  final double creditAmount;

  const Sale({
    required this.id,
    this.invoiceNumber = 0,
    required this.createdAt,
    required this.items,
    required this.totalAmount,
    required this.totalCost,
    this.discountAmount = 0.0,
    this.amountPaid = 0.0,
    this.changeGiven = 0.0,
    this.isCancelled = false,
    this.isCreditSale = false,
    this.customerName = '',
    this.creditAmount = 0.0,
  });

  double get subtotal => totalAmount + discountAmount;
  double get netProfit => totalAmount - totalCost;

  Sale copyWith({
    String? id,
    int? invoiceNumber,
    DateTime? createdAt,
    List<SaleItem>? items,
    double? totalAmount,
    double? totalCost,
    double? discountAmount,
    double? amountPaid,
    double? changeGiven,
    bool? isCancelled,
    bool? isCreditSale,
    String? customerName,
    double? creditAmount,
  }) {
    return Sale(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      totalCost: totalCost ?? this.totalCost,
      discountAmount: discountAmount ?? this.discountAmount,
      amountPaid: amountPaid ?? this.amountPaid,
      changeGiven: changeGiven ?? this.changeGiven,
      isCancelled: isCancelled ?? this.isCancelled,
      isCreditSale: isCreditSale ?? this.isCreditSale,
      customerName: customerName ?? this.customerName,
      creditAmount: creditAmount ?? this.creditAmount,
    );
  }

  @override
  List<Object?> get props => [
        id,
        invoiceNumber,
        createdAt,
        items,
        totalAmount,
        totalCost,
        discountAmount,
        amountPaid,
        changeGiven,
        isCancelled,
        isCreditSale,
        customerName,
        creditAmount,
      ];
}
