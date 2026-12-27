import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/localization/app_localizations.dart';
import '../../domain/entities/audit_log_entry.dart';
import '../bloc/audit_log_cubit.dart';

class AuditLogPage extends StatefulWidget {
  const AuditLogPage({super.key});

  @override
  State<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends State<AuditLogPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AuditLogCubit>().loadLogs();
    _searchController.addListener(() {
      context.read<AuditLogCubit>().setQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _copyLogsToClipboard(
      BuildContext context, List<AuditLogEntry> entries) async {
    if (entries.isEmpty) return;
    final buffer = StringBuffer();
    buffer.writeln('=== DOKANI AUDIT LOG ===');
    for (final e in entries) {
      final dt = DateFormat('dd/MM/yyyy HH:mm:ss').format(e.createdAt);
      final typeLabel = _typeLabel(context, e.type);
      buffer.writeln(
          '[$dt] $typeLabel | ${e.title} | ${e.amount.toStringAsFixed(2)} ${context.tr('currency')}');
      if (e.details.isNotEmpty) {
        buffer.writeln('  ${e.details.replaceAll('\n', ' | ')}');
      }
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('logCopiedSuccess')),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  String _typeLabel(BuildContext context, String type) {
    switch (type) {
      case AuditEventType.saleCash:
        return context.tr('logSaleCash');
      case AuditEventType.saleCredit:
        return context.tr('logSaleCredit');
      case AuditEventType.saleCancelled:
        return context.tr('logSaleCancelled');
      case AuditEventType.creditPayment:
        return context.tr('logCreditPayment');
      case AuditEventType.creditDebtManual:
        return context.tr('logCreditDebtManual');
      case AuditEventType.productAdded:
        return context.tr('logProductAdded');
      case AuditEventType.productUpdated:
        return context.tr('logProductUpdated');
      case AuditEventType.productDeleted:
        return context.tr('logProductDeleted');
      default:
        return type;
    }
  }

  ({IconData icon, Color color}) _typeStyle(String type, Color primaryColor) {
    switch (type) {
      case AuditEventType.saleCash:
        return (icon: Icons.receipt_long_rounded, color: const Color(0xFF059669));
      case AuditEventType.saleCredit:
        return (icon: Icons.menu_book_rounded, color: const Color(0xFFB45309));
      case AuditEventType.saleCancelled:
        return (icon: Icons.cancel_outlined, color: const Color(0xFFDC2626));
      case AuditEventType.creditPayment:
        return (icon: Icons.payments_outlined, color: const Color(0xFF0D9488));
      case AuditEventType.creditDebtManual:
        return (icon: Icons.post_add_rounded, color: const Color(0xFFEA580C));
      case AuditEventType.productAdded:
        return (icon: Icons.add_box_outlined, color: primaryColor);
      case AuditEventType.productUpdated:
        return (icon: Icons.edit_note_rounded, color: const Color(0xFF4F46E5));
      case AuditEventType.productDeleted:
        return (icon: Icons.delete_outline_rounded, color: Colors.red);
      default:
        return (icon: Icons.history_rounded, color: Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return BlocBuilder<AuditLogCubit, AuditLogState>(
      builder: (context, state) {
        final entries = state.filteredLogs;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              context.tr('auditLogTitle'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: primaryColor),
              onPressed: () => context.pop(),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.copy_all_rounded, color: primaryColor),
                tooltip: context.tr('copyLog'),
                onPressed: entries.isEmpty
                    ? null
                    : () => _copyLogsToClipboard(context, entries),
              ),
            ],
          ),
          body: Column(
            children: [
              // 1. Manual Reconciliation Summary Strip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _miniRecap(
                          label: context.tr('logRecapCash'),
                          value:
                              '${state.filteredCashSalesTotal.toStringAsFixed(2)} ${context.tr('currency')}',
                          color: const Color(0xFF6EE7B7),
                        ),
                      ),
                      Container(width: 1, height: 28, color: Colors.white24),
                      Expanded(
                        child: _miniRecap(
                          label: context.tr('logRecapCredit'),
                          value:
                              '${state.filteredCreditSalesTotal.toStringAsFixed(2)} ${context.tr('currency')}',
                          color: const Color(0xFFFCD34D),
                        ),
                      ),
                      Container(width: 1, height: 28, color: Colors.white24),
                      Expanded(
                        child: _miniRecap(
                          label: context.tr('logRecapPayments'),
                          value:
                              '${state.filteredPaymentsTotal.toStringAsFixed(2)} ${context.tr('currency')}',
                          color: const Color(0xFF93C5FD),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Search Input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: context.tr('searchLogHint'),
                    prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                    suffixIcon: state.query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 3. Category Filter Pills
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _filterChip(
                      context,
                      label: '${context.tr('periodAll')} (${state.logs.length})',
                      selected: state.filter == AuditLogFilter.all,
                      color: primaryColor,
                      onTap: () => context
                          .read<AuditLogCubit>()
                          .setFilter(AuditLogFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      context,
                      label: context.tr('logFilterSales'),
                      selected: state.filter == AuditLogFilter.sales,
                      color: const Color(0xFF059669),
                      onTap: () => context
                          .read<AuditLogCubit>()
                          .setFilter(AuditLogFilter.sales),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      context,
                      label: context.tr('logFilterCredit'),
                      selected: state.filter == AuditLogFilter.credit,
                      color: const Color(0xFFB45309),
                      onTap: () => context
                          .read<AuditLogCubit>()
                          .setFilter(AuditLogFilter.credit),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      context,
                      label: context.tr('logFilterProducts'),
                      selected: state.filter == AuditLogFilter.products,
                      color: const Color(0xFF4F46E5),
                      onTap: () => context
                          .read<AuditLogCubit>()
                          .setFilter(AuditLogFilter.products),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 4. Date-Grouped Timeline List
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history_toggle_off_rounded,
                                  size: 48, color: Colors.grey[300]),
                              const SizedBox(height: 10),
                              Text(
                                context.tr('noAuditLogs'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final dayKey =
                              DateFormat('dd/MM/yyyy').format(entry.createdAt);
                          final prevDayKey = index > 0
                              ? DateFormat('dd/MM/yyyy')
                                  .format(entries[index - 1].createdAt)
                              : null;
                          final showDateHeader = dayKey != prevDayKey;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showDateHeader)
                                Padding(
                                  padding: EdgeInsets.only(
                                      top: index == 0 ? 2 : 12, bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        dayKey,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              _buildLogCard(context, entry, primaryColor),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogCard(
    BuildContext context,
    AuditLogEntry entry,
    Color primaryColor,
  ) {
    final style = _typeStyle(entry.type, primaryColor);
    final timeStr = DateFormat('HH:mm:ss').format(entry.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(style.icon, size: 18, color: style.color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: style.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _typeLabel(context, entry.type),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: style.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: Colors.grey[500],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (entry.amount > 0)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '${entry.amount.toStringAsFixed(2)} ${context.tr('currency')}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: style.color,
                      decoration: entry.type == AuditEventType.saleCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          if (entry.details.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Text(
                entry.details,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[800],
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniRecap({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? color : Colors.grey[300]!),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : Colors.grey[700],
          ),
        ),
      ),
    );
  }
}
