import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';
import '../../domain/entities/credit_customer.dart';
import '../bloc/credit_bloc.dart';
import '../bloc/credit_event.dart';
import '../bloc/credit_state.dart';

class CreditBookPage extends StatefulWidget {
  const CreditBookPage({super.key});

  @override
  State<CreditBookPage> createState() => _CreditBookPageState();
}

class _CreditBookPageState extends State<CreditBookPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _onlyWithDebt = false;

  @override
  void initState() {
    super.initState();
    context.read<CreditBloc>().add(LoadCreditsEvent());
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showAddOrEditCustomerDialog(
      BuildContext context, {CreditCustomer? existing}) async {
    final result = await showDialog<({String name, String phone})>(
      context: context,
      builder: (_) => _CustomerFormDialog(existing: existing),
    );
    if (result != null && context.mounted) {
      if (existing == null) {
        context.read<CreditBloc>().add(
              AddCreditCustomerEvent(name: result.name, phone: result.phone),
            );
      } else {
        context.read<CreditBloc>().add(
              UpdateCreditCustomerEvent(
                existing.copyWith(name: result.name, phone: result.phone),
              ),
            );
      }
    }
  }

  Future<void> _showAmountTransactionDialog(
    BuildContext context, {
    required CreditCustomer customer,
    required bool isPayment,
  }) async {
    final result = await showDialog<({double amount, String note})>(
      context: context,
      builder: (_) => _CreditAmountDialog(
        customer: customer,
        isPayment: isPayment,
      ),
    );
    if (result != null && result.amount > 0 && context.mounted) {
      if (isPayment) {
        context.read<CreditBloc>().add(
              RecordPaymentEvent(
                customerId: customer.id,
                amount: result.amount,
                note: result.note,
              ),
            );
      } else {
        context.read<CreditBloc>().add(
              RecordDebtEvent(
                customerId: customer.id,
                amount: result.amount,
                note: result.note,
              ),
            );
      }
    }
  }

  void _confirmDeleteCustomer(BuildContext context, CreditCustomer customer) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(context.tr('deleteCustomerTitle')),
        content: Text(
          '${context.tr('deleteCustomerMessage')} (${customer.name})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('cancel'),
                style: TextStyle(color: Colors.grey[600])),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context
                  .read<CreditBloc>()
                  .add(DeleteCreditCustomerEvent(customer.id));
            },
            child: Text(
              context.tr('delete'),
              style: const TextStyle(
                  color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showCustomerLedgerSheet(BuildContext context, String customerId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return BlocBuilder<CreditBloc, CreditState>(
          builder: (context, state) {
            final customer = state.customers
                .where((c) => c.id == customerId)
                .firstOrNull;
            if (customer == null) {
              return const SizedBox(height: 120);
            }
            final txs = state.transactionsFor(customer.id);
            final hasDebt = customer.balance > 0.001;

            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.82,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (customer.phone.isNotEmpty)
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      customer.phone,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[600]),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _showAddOrEditCustomerDialog(
                                context,
                                existing: customer),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 20),
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _confirmDeleteCustomer(context, customer);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Current Balance Banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: hasDebt
                              ? Colors.red.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: hasDebt
                                ? Colors.red.shade200
                                : Colors.green.shade200,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.tr('currentDebtBalance'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: hasDebt
                                    ? Colors.red.shade800
                                    : Colors.green.shade800,
                              ),
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                '${customer.balance.toStringAsFixed(2)} ${context.tr('currency')}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                  color: hasDebt
                                      ? Colors.red.shade700
                                      : Colors.green.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Two Primary Action Buttons: Pay Debt / Add Manual Debt
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF059669),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.payments_outlined,
                                  size: 18),
                              label: Text(
                                context.tr('recordPayment'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              onPressed: hasDebt
                                  ? () => _showAmountTransactionDialog(
                                        context,
                                        customer: customer,
                                        isPayment: true,
                                      )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFDC2626),
                                side: const BorderSide(
                                    color: Color(0xFFDC2626)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.add_circle_outline,
                                  size: 18),
                              label: Text(
                                context.tr('addManualDebt'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              onPressed: () => _showAmountTransactionDialog(
                                context,
                                customer: customer,
                                isPayment: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.tr('creditHistory'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (txs.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              context.tr('noCreditTransactions'),
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey[500]),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: txs.length,
                            separatorBuilder: (_, __) =>
                                Divider(height: 1, color: Colors.grey[200]),
                            itemBuilder: (_, idx) {
                              final tx = txs[idx];
                              final dateStr = DateFormat('dd/MM/yyyy · HH:mm')
                                  .format(tx.createdAt);
                              final title = tx.isPayment
                                  ? context.tr('paymentLabel')
                                  : (tx.invoiceNumber != null
                                      ? '${context.tr('invoice')} #${tx.invoiceNumber}'
                                      : context.tr('debtLabel'));

                              return ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 2, vertical: 2),
                                leading: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: (tx.isPayment
                                            ? Colors.green
                                            : Colors.red)
                                        .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    tx.isPayment
                                        ? Icons.south_west_rounded
                                        : Icons.north_east_rounded,
                                    size: 18,
                                    color: tx.isPayment
                                        ? Colors.green[700]
                                        : Colors.red[700],
                                  ),
                                ),
                                title: Text(
                                  tx.note.isNotEmpty
                                      ? '$title · ${tx.note}'
                                      : title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  dateStr,
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.grey[600]),
                                ),
                                trailing: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    '${tx.isPayment ? '-' : '+'}${tx.amount.toStringAsFixed(2)} ${context.tr('currency')}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: tx.isPayment
                                          ? Colors.green[700]
                                          : Colors.red[700],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('creditBook'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.history_rounded, color: primaryColor),
            tooltip: context.tr('auditLogTitle'),
            onPressed: () => context.push('/audit-log'),
          ),
        ],
      ),
      body: BlocConsumer<CreditBloc, CreditState>(
        listenWhen: (prev, curr) =>
            prev.messageVersion != curr.messageVersion &&
            curr.messageKey != null,
        listener: (context, state) {
          if (state.messageKey != null) {
            final isError = state.status == CreditStatus.error;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(context.tr(state.messageKey!)),
                  backgroundColor: isError ? Colors.red : Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
        builder: (context, state) {
          final filtered = state.customers.where((c) {
            if (_onlyWithDebt && c.balance <= 0.001) return false;
            if (_query.isEmpty) return true;
            return c.name.toLowerCase().contains(_query) ||
                c.phone.toLowerCase().contains(_query);
          }).toList();

          return Column(
            children: [
              // 1. Hero Summary Card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [Color(0xFFB45309), Color(0xFF78350F)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB45309).withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('totalOutstandingDebt'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${state.totalOutstandingDebt.toStringAsFixed(2)} ${context.tr('currency')}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr('activeDebtors'),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                  ),
                                  Text(
                                    '${state.activeDebtorsCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                                width: 1, height: 26, color: Colors.white24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr('collectedToday'),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                  ),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      '${state.todayPaymentsCollected.toStringAsFixed(2)} ${context.tr('currency')}',
                                      style: const TextStyle(
                                        color: Color(0xFF86EFAC),
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Search & Filter Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: context.tr('searchCustomerHint'),
                          prefixIcon:
                              Icon(Icons.search, color: Colors.grey[400]),
                          suffixIcon: _query.isNotEmpty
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
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () =>
                                setState(() => _onlyWithDebt = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: !_onlyWithDebt
                                    ? primaryColor
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                '${context.tr('periodAll')} (${state.customers.length})',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: !_onlyWithDebt
                                      ? Colors.white
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _onlyWithDebt = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: _onlyWithDebt
                                    ? const Color(0xFFB45309)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                '${context.tr('filterDebtors')} (${state.activeDebtorsCount})',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _onlyWithDebt
                                      ? Colors.white
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 3. Customers List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.menu_book_outlined,
                                  size: 48, color: Colors.grey[300]),
                              const SizedBox(height: 10),
                              Text(
                                state.customers.isEmpty
                                    ? context.tr('noCreditCustomers')
                                    : context.tr('noMatchSearch'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final customer = filtered[index];
                          final hasDebt = customer.balance > 0.001;
                          final initial = customer.name.trim().isNotEmpty
                              ? customer.name.trim().characters.first
                                  .toUpperCase()
                              : '?';

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey[200]!),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ListTile(
                              onTap: () => _showCustomerLedgerSheet(
                                  context, customer.id),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              leading: CircleAvatar(
                                backgroundColor: hasDebt
                                    ? const Color(0xFFFEF3C7)
                                    : Colors.green.shade50,
                                child: Text(
                                  initial,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: hasDebt
                                        ? const Color(0xFFB45309)
                                        : Colors.green[700],
                                  ),
                                ),
                              ),
                              title: Text(
                                customer.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                customer.phone.isNotEmpty
                                    ? customer.phone
                                    : DateFormat('dd/MM/yyyy')
                                        .format(customer.updatedAt),
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600]),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (hasDebt)
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(
                                            '${customer.balance.toStringAsFixed(2)} ${context.tr('currency')}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                              color: Color(0xFFDC2626),
                                            ),
                                          ),
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            context.tr('settled'),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green[700],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (hasDebt) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => _showAmountTransactionDialog(
                                        context,
                                        customer: customer,
                                        isPayment: true,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF059669)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          context.tr('payShort'),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF059669),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOrEditCustomerDialog(context),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(
          context.tr('addCustomer'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _CustomerFormDialog extends StatefulWidget {
  final CreditCustomer? existing;
  const _CustomerFormDialog({this.existing});

  @override
  State<_CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<_CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _phoneController =
        TextEditingController(text: widget.existing?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(
        context,
        (
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.existing == null
            ? context.tr('addCustomer')
            : context.tr('editCustomer'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: context.tr('customerNameLabel'),
                hintText: context.tr('customerNameHint'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
              validator: AppValidators.required(context.tr('required')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.tr('customerPhoneLabel'),
                hintText: '0612345678',
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _submit,
          child: Text(context.tr('save')),
        ),
      ],
    );
  }
}

class _CreditAmountDialog extends StatefulWidget {
  final CreditCustomer customer;
  final bool isPayment;

  const _CreditAmountDialog({
    required this.customer,
    required this.isPayment,
  });

  @override
  State<_CreditAmountDialog> createState() => _CreditAmountDialogState();
}

class _CreditAmountDialogState extends State<_CreditAmountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final amount = AppValidators.parsePrice(_amountController.text)!;
      if (amount <= 0) return;
      Navigator.pop(
        context,
        (amount: amount, note: _noteController.text.trim()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        widget.isPayment ? const Color(0xFF059669) : const Color(0xFFDC2626);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.isPayment
            ? '${context.tr('recordPayment')} · ${widget.customer.name}'
            : '${context.tr('addManualDebt')} · ${widget.customer.name}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _amountController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: context.tr('quickSaleAmount'),
                hintText: '0.00',
                prefixText: '${context.tr('currency')} ',
              ),
              validator: AppValidators.price(
                requiredMessage: context.tr('priceRequired'),
                invalidMessage: context.tr('priceInvalid'),
                negativeMessage: context.tr('priceNegative'),
              ),
            ),
            if (widget.isPayment && widget.customer.balance > 0) ...[
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  _amountController.text =
                      widget.customer.balance.toStringAsFixed(2);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    '${context.tr('payFullDebt')} (${widget.customer.balance.toStringAsFixed(2)} ${context.tr('currency')})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.tr('quickSaleNoteLabel'),
                hintText: context.tr('creditNoteHint'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _submit,
          child: Text(context.tr('confirm')),
        ),
      ],
    );
  }
}
