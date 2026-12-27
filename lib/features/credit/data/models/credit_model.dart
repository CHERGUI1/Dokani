import 'package:hive/hive.dart';
import '../../domain/entities/credit_customer.dart';

class CreditTransactionModel {
  final String id;
  final String customerId;
  final String type;
  final double amount;
  final String note;
  final String? saleId;
  final int? invoiceNumber;
  final int createdAtMillis;

  const CreditTransactionModel({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    required this.note,
    this.saleId,
    this.invoiceNumber,
    required this.createdAtMillis,
  });

  factory CreditTransactionModel.fromEntity(CreditTransaction tx) {
    return CreditTransactionModel(
      id: tx.id,
      customerId: tx.customerId,
      type: tx.type,
      amount: tx.amount,
      note: tx.note,
      saleId: tx.saleId,
      invoiceNumber: tx.invoiceNumber,
      createdAtMillis: tx.createdAt.millisecondsSinceEpoch,
    );
  }

  CreditTransaction toEntity() {
    return CreditTransaction(
      id: id,
      customerId: customerId,
      type: type,
      amount: amount,
      note: note,
      saleId: saleId,
      invoiceNumber: invoiceNumber,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
    );
  }
}

class CreditCustomerModel {
  final String id;
  final String name;
  final String phone;
  final double balance;
  final int createdAtMillis;
  final int updatedAtMillis;

  const CreditCustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.balance,
    required this.createdAtMillis,
    required this.updatedAtMillis,
  });

  factory CreditCustomerModel.fromEntity(CreditCustomer customer) {
    return CreditCustomerModel(
      id: customer.id,
      name: customer.name,
      phone: customer.phone,
      balance: customer.balance,
      createdAtMillis: customer.createdAt.millisecondsSinceEpoch,
      updatedAtMillis: customer.updatedAt.millisecondsSinceEpoch,
    );
  }

  CreditCustomer toEntity() {
    return CreditCustomer(
      id: id,
      name: name,
      phone: phone,
      balance: balance,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtMillis),
    );
  }
}

class CreditTransactionModelAdapter extends TypeAdapter<CreditTransactionModel> {
  @override
  final int typeId = 4;

  @override
  CreditTransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CreditTransactionModel(
      id: (fields[0] as String?) ?? '',
      customerId: (fields[1] as String?) ?? '',
      type: (fields[2] as String?) ?? CreditTransactionType.debt,
      amount: (fields[3] as num?)?.toDouble() ?? 0.0,
      note: (fields[4] as String?) ?? '',
      saleId: fields[5] as String?,
      invoiceNumber: fields[6] as int?,
      createdAtMillis:
          (fields[7] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  void write(BinaryWriter writer, CreditTransactionModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.note)
      ..writeByte(5)
      ..write(obj.saleId)
      ..writeByte(6)
      ..write(obj.invoiceNumber)
      ..writeByte(7)
      ..write(obj.createdAtMillis);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditTransactionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CreditCustomerModelAdapter extends TypeAdapter<CreditCustomerModel> {
  @override
  final int typeId = 5;

  @override
  CreditCustomerModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final now = DateTime.now().millisecondsSinceEpoch;
    return CreditCustomerModel(
      id: (fields[0] as String?) ?? '',
      name: (fields[1] as String?) ?? '',
      phone: (fields[2] as String?) ?? '',
      balance: (fields[3] as num?)?.toDouble() ?? 0.0,
      createdAtMillis: (fields[4] as int?) ?? now,
      updatedAtMillis: (fields[5] as int?) ?? now,
    );
  }

  @override
  void write(BinaryWriter writer, CreditCustomerModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.phone)
      ..writeByte(3)
      ..write(obj.balance)
      ..writeByte(4)
      ..write(obj.createdAtMillis)
      ..writeByte(5)
      ..write(obj.updatedAtMillis);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditCustomerModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
