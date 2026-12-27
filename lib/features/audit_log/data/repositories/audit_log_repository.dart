import 'package:uuid/uuid.dart';
import '../../../../core/data/hive_database.dart';
import '../../domain/entities/audit_log_entry.dart';
import '../models/audit_log_model.dart';

class AuditLogRepository {
  Future<void> append({
    required String type,
    required String title,
    required String details,
    double amount = 0.0,
    String? referenceId,
    int? invoiceNumber,
  }) async {
    try {
      final entry = AuditLogEntry(
        id: const Uuid().v4(),
        type: type,
        title: title,
        details: details,
        amount: amount,
        referenceId: referenceId,
        invoiceNumber: invoiceNumber,
        createdAt: DateTime.now(),
      );
      await HiveDatabase.auditLogsBox
          .put(entry.id, AuditLogModel.fromEntity(entry));
    } catch (_) {
      // Logging must never block primary POS operations
    }
  }

  List<AuditLogEntry> getAllLogs() {
    try {
      final list = HiveDatabase.auditLogsBox.values
          .map((m) => m.toEntity())
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (_) {
      return const [];
    }
  }
}
