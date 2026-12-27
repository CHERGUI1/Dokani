import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/audit_log_repository.dart';
import '../../domain/entities/audit_log_entry.dart';

enum AuditLogFilter { all, sales, credit, products }

class AuditLogState extends Equatable {
  final List<AuditLogEntry> logs;
  final AuditLogFilter filter;
  final String query;

  const AuditLogState({
    this.logs = const [],
    this.filter = AuditLogFilter.all,
    this.query = '',
  });

  List<AuditLogEntry> get filteredLogs {
    final q = query.trim().toLowerCase();
    return logs.where((entry) {
      switch (filter) {
        case AuditLogFilter.all:
          break;
        case AuditLogFilter.sales:
          if (!entry.isSaleCategory) return false;
          break;
        case AuditLogFilter.credit:
          if (!entry.isCreditCategory) return false;
          break;
        case AuditLogFilter.products:
          if (!entry.isProductCategory) return false;
          break;
      }
      if (q.isEmpty) return true;
      return entry.title.toLowerCase().contains(q) ||
          entry.details.toLowerCase().contains(q) ||
          (entry.invoiceNumber?.toString().contains(q) ?? false);
    }).toList();
  }

  double get filteredCashSalesTotal => filteredLogs
      .where((e) => e.type == AuditEventType.saleCash)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get filteredCreditSalesTotal => filteredLogs
      .where((e) =>
          e.type == AuditEventType.saleCredit ||
          e.type == AuditEventType.creditDebtManual)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get filteredPaymentsTotal => filteredLogs
      .where((e) => e.type == AuditEventType.creditPayment)
      .fold(0.0, (sum, e) => sum + e.amount);

  AuditLogState copyWith({
    List<AuditLogEntry>? logs,
    AuditLogFilter? filter,
    String? query,
  }) {
    return AuditLogState(
      logs: logs ?? this.logs,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [logs, filter, query];
}

class AuditLogCubit extends Cubit<AuditLogState> {
  final AuditLogRepository repository;

  AuditLogCubit({required this.repository}) : super(const AuditLogState());

  void loadLogs() {
    emit(state.copyWith(logs: repository.getAllLogs()));
  }

  void setFilter(AuditLogFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  void setQuery(String query) {
    emit(state.copyWith(query: query));
  }
}
