import 'package:hive/hive.dart';
import '../../domain/entities/audit_log_entry.dart';

class AuditLogModel {
  final String id;
  final String type;
  final String title;
  final String details;
  final double amount;
  final String? referenceId;
  final int? invoiceNumber;
  final int createdAtMillis;

  const AuditLogModel({
    required this.id,
    required this.type,
    required this.title,
    required this.details,
    required this.amount,
    this.referenceId,
    this.invoiceNumber,
    required this.createdAtMillis,
  });

  factory AuditLogModel.fromEntity(AuditLogEntry entry) {
    return AuditLogModel(
      id: entry.id,
      type: entry.type,
      title: entry.title,
      details: entry.details,
      amount: entry.amount,
      referenceId: entry.referenceId,
      invoiceNumber: entry.invoiceNumber,
      createdAtMillis: entry.createdAt.millisecondsSinceEpoch,
    );
  }

  AuditLogEntry toEntity() {
    return AuditLogEntry(
      id: id,
      type: type,
      title: title,
      details: details,
      amount: amount,
      referenceId: referenceId,
      invoiceNumber: invoiceNumber,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
    );
  }
}

class AuditLogModelAdapter extends TypeAdapter<AuditLogModel> {
  @override
  final int typeId = 6;

  @override
  AuditLogModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AuditLogModel(
      id: (fields[0] as String?) ?? '',
      type: (fields[1] as String?) ?? AuditEventType.saleCash,
      title: (fields[2] as String?) ?? '',
      details: (fields[3] as String?) ?? '',
      amount: (fields[4] as num?)?.toDouble() ?? 0.0,
      referenceId: fields[5] as String?,
      invoiceNumber: fields[6] as int?,
      createdAtMillis:
          (fields[7] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  void write(BinaryWriter writer, AuditLogModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.details)
      ..writeByte(4)
      ..write(obj.amount)
      ..writeByte(5)
      ..write(obj.referenceId)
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
      other is AuditLogModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
