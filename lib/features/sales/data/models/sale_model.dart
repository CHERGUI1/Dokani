import 'package:hive/hive.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/sale.dart';

class SaleItemModel extends SaleItem {
  const SaleItemModel({
    required super.productId,
    required super.productName,
    required super.barcode,
    super.unit = ProductUnit.piece,
    required super.unitPrice,
    super.costPrice = 0.0,
    required super.quantity,
    super.isQuickSale = false,
  });

  factory SaleItemModel.fromEntity(SaleItem item) {
    return SaleItemModel(
      productId: item.productId,
      productName: item.productName,
      barcode: item.barcode,
      unit: item.unit,
      unitPrice: item.unitPrice,
      costPrice: item.costPrice,
      quantity: item.quantity,
      isQuickSale: item.isQuickSale,
    );
  }

  SaleItem toEntity() {
    return SaleItem(
      productId: productId,
      productName: productName,
      barcode: barcode,
      unit: unit,
      unitPrice: unitPrice,
      costPrice: costPrice,
      quantity: quantity,
      isQuickSale: isQuickSale,
    );
  }
}

class SaleModel {
  final String id;
  final int invoiceNumber;
  final int createdAtMillis;
  final List<SaleItemModel> items;
  final double totalAmount;
  final double totalCost;
  final double discountAmount;
  final double amountPaid;
  final double changeGiven;
  final bool isCancelled;
  final bool isCreditSale;
  final String customerName;
  final double creditAmount;

  const SaleModel({
    required this.id,
    required this.invoiceNumber,
    required this.createdAtMillis,
    required this.items,
    required this.totalAmount,
    required this.totalCost,
    this.discountAmount = 0.0,
    required this.amountPaid,
    required this.changeGiven,
    required this.isCancelled,
    this.isCreditSale = false,
    this.customerName = '',
    this.creditAmount = 0.0,
  });

  factory SaleModel.fromEntity(Sale sale) {
    return SaleModel(
      id: sale.id,
      invoiceNumber: sale.invoiceNumber,
      createdAtMillis: sale.createdAt.millisecondsSinceEpoch,
      items: sale.items.map(SaleItemModel.fromEntity).toList(),
      totalAmount: sale.totalAmount,
      totalCost: sale.totalCost,
      discountAmount: sale.discountAmount,
      amountPaid: sale.amountPaid,
      changeGiven: sale.changeGiven,
      isCancelled: sale.isCancelled,
      isCreditSale: sale.isCreditSale,
      customerName: sale.customerName,
      creditAmount: sale.creditAmount,
    );
  }

  Sale toEntity() {
    return Sale(
      id: id,
      invoiceNumber: invoiceNumber,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      items: items.map((e) => e.toEntity()).toList(),
      totalAmount: totalAmount,
      totalCost: totalCost,
      discountAmount: discountAmount,
      amountPaid: amountPaid,
      changeGiven: changeGiven,
      isCancelled: isCancelled,
      isCreditSale: isCreditSale,
      customerName: customerName,
      creditAmount: creditAmount,
    );
  }
}

class SaleItemModelAdapter extends TypeAdapter<SaleItemModel> {
  @override
  final int typeId = 2;

  @override
  SaleItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SaleItemModel(
      productId: (fields[0] as String?) ?? '',
      productName: (fields[1] as String?) ?? '',
      barcode: (fields[2] as String?) ?? '',
      unit: (fields[3] as String?) ?? ProductUnit.piece,
      unitPrice: (fields[4] as num?)?.toDouble() ?? 0.0,
      costPrice: (fields[5] as num?)?.toDouble() ?? 0.0,
      quantity: (fields[6] as num?)?.toDouble() ?? 1.0,
      isQuickSale: (fields[7] as bool?) ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, SaleItemModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.productName)
      ..writeByte(2)
      ..write(obj.barcode)
      ..writeByte(3)
      ..write(obj.unit)
      ..writeByte(4)
      ..write(obj.unitPrice)
      ..writeByte(5)
      ..write(obj.costPrice)
      ..writeByte(6)
      ..write(obj.quantity)
      ..writeByte(7)
      ..write(obj.isQuickSale);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaleItemModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SaleModelAdapter extends TypeAdapter<SaleModel> {
  @override
  final int typeId = 3;

  @override
  SaleModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SaleModel(
      id: (fields[0] as String?) ?? '',
      invoiceNumber: (fields[1] as int?) ?? 0,
      createdAtMillis:
          (fields[2] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      items: (fields[3] as List?)?.cast<SaleItemModel>() ?? const [],
      totalAmount: (fields[4] as num?)?.toDouble() ?? 0.0,
      totalCost: (fields[5] as num?)?.toDouble() ?? 0.0,
      amountPaid: (fields[6] as num?)?.toDouble() ?? 0.0,
      changeGiven: (fields[7] as num?)?.toDouble() ?? 0.0,
      isCancelled: (fields[8] as bool?) ?? false,
      discountAmount: (fields[9] as num?)?.toDouble() ?? 0.0,
      isCreditSale: (fields[10] as bool?) ?? false,
      customerName: (fields[11] as String?) ?? '',
      creditAmount: (fields[12] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  void write(BinaryWriter writer, SaleModel obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.invoiceNumber)
      ..writeByte(2)
      ..write(obj.createdAtMillis)
      ..writeByte(3)
      ..write(obj.items)
      ..writeByte(4)
      ..write(obj.totalAmount)
      ..writeByte(5)
      ..write(obj.totalCost)
      ..writeByte(6)
      ..write(obj.amountPaid)
      ..writeByte(7)
      ..write(obj.changeGiven)
      ..writeByte(8)
      ..write(obj.isCancelled)
      ..writeByte(9)
      ..write(obj.discountAmount)
      ..writeByte(10)
      ..write(obj.isCreditSale)
      ..writeByte(11)
      ..write(obj.customerName)
      ..writeByte(12)
      ..write(obj.creditAmount);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaleModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
