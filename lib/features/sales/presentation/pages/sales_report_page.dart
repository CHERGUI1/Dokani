import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/localization/app_localizations.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/bloc/product_bloc.dart';
import '../../domain/entities/sale.dart';
import '../bloc/sales_bloc.dart';
import '../bloc/sales_event.dart';
import '../bloc/sales_state.dart';
import '../widgets/sales_charts.dart';

enum _ProductRankTab { topSelling, mostProfitable, slowMoving }

enum _InvoiceFilter { all, active, cancelled }

class SalesReportPage extends StatefulWidget {
  const SalesReportPage({super.key});

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  _ProductRankTab _productTab = _ProductRankTab.topSelling;
  _InvoiceFilter _invoiceFilter = _InvoiceFilter.all;

  @override
  void initState() {
    super.initState();
    context.read<SalesBloc>().add(LoadSalesEvent());
    context.read<ProductBloc>().add(LoadProducts());
  }

  void _showInvoiceDetail(BuildContext context, Sale sale) {
    final primaryColor = Theme.of(context).primaryColor;
    final dateStr = DateFormat('dd/MM/yyyy  HH:mm').format(sale.createdAt);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78,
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.tr('invoice')} #${sale.invoiceNumber}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dateStr,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      if (sale.isCancelled)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            context.tr('cancelled'),
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: sale.items.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: Colors.grey[200]),
                      itemBuilder: (_, idx) {
                        final item = sale.items[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.productName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item.formattedQuantity()} × ${item.unitPrice.toStringAsFixed(2)} ${context.tr('currency')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  '${item.total.toStringAsFixed(2)} ${context.tr('currency')}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 6),
                  if (sale.discountAmount > 0) ...[
                    _summaryRow(
                      context.tr('subtotal'),
                      '${sale.subtotal.toStringAsFixed(2)} ${context.tr('currency')}',
                    ),
                    const SizedBox(height: 4),
                    _summaryRow(
                      context.tr('discount'),
                      '-${sale.discountAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                      valueColor: const Color(0xFFDC2626),
                    ),
                    const SizedBox(height: 4),
                  ],
                  _summaryRow(
                    context.tr('grandTotal'),
                    '${sale.totalAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                    isBold: true,
                    valueColor: primaryColor,
                  ),
                  if (sale.totalCost > 0) ...[
                    const SizedBox(height: 4),
                    _summaryRow(
                      context.tr('netProfit'),
                      '${sale.netProfit.toStringAsFixed(2)} ${context.tr('currency')}',
                      valueColor: Colors.green[700],
                    ),
                  ],
                  if (sale.isCreditSale) ...[
                    const SizedBox(height: 4),
                    _summaryRow(
                      '${context.tr('creditBadge')} (${sale.customerName})',
                      '${sale.creditAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                      valueColor: const Color(0xFFB45309),
                    ),
                  ],
                  if (sale.amountPaid > 0) ...[
                    const SizedBox(height: 4),
                    _summaryRow(
                      context.tr('amountReceived'),
                      '${sale.amountPaid.toStringAsFixed(2)} ${context.tr('currency')}',
                    ),
                    const SizedBox(height: 4),
                    _summaryRow(
                      context.tr('changeToReturn'),
                      '${sale.changeGiven.toStringAsFixed(2)} ${context.tr('currency')}',
                    ),
                  ],
                  if (!sale.isCancelled) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: BorderSide(
                            color: Colors.red.withValues(alpha: 0.5)),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: Text(context.tr('cancelInvoice')),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _confirmCancelInvoice(context, sale);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmCancelInvoice(BuildContext context, Sale sale) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(context.tr('cancelInvoiceTitle')),
          content: Text(
            '${context.tr('cancelInvoiceMessage')} (#${sale.invoiceNumber})',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                context.tr('cancel'),
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<SalesBloc>().add(CancelSaleEvent(sale.id));
              },
              child: Text(
                context.tr('confirm'),
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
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
          context.tr('salesReports'),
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
      body: BlocConsumer<SalesBloc, SalesState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            (curr.status == SalesStatus.success ||
                curr.status == SalesStatus.error),
        listener: (context, state) {
          if (state.status == SalesStatus.success && state.messageKey != null) {
            context.read<ProductBloc>().add(LoadProducts());
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(context.tr(state.messageKey!)),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          } else if (state.status == SalesStatus.error &&
              state.messageKey != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(context.tr(state.messageKey!)),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
        builder: (context, state) {
          return BlocBuilder<ProductBloc, ProductState>(
            builder: (context, productState) {
              final catalog = productState.products;
              final filteredInvoices = state.filteredSales.where((s) {
                switch (_invoiceFilter) {
                  case _InvoiceFilter.all:
                    return true;
                  case _InvoiceFilter.active:
                    return !s.isCancelled;
                  case _InvoiceFilter.cancelled:
                    return s.isCancelled;
                }
              }).toList();

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<SalesBloc>().add(LoadSalesEvent());
                  context.read<ProductBloc>().add(LoadProducts());
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                  children: [
                    // 1. Period Filter Tabs
                    _buildPeriodSelector(context, state.selectedPeriod),
                    const SizedBox(height: 14),

                    // 2. Hero Executive Revenue & Profit Gradient Banner
                    _buildHeroBanner(context, state, primaryColor),
                    const SizedBox(height: 14),

                    // 3. Bento KPI Grid (4 Essential Quick Metrics)
                    _buildKpiGrid(context, state, primaryColor),
                    const SizedBox(height: 18),

                    // 4. Interactive Revenue & Profit Chart
                    _buildSectionCard(
                      icon: Icons.bar_chart_rounded,
                      iconColor: primaryColor,
                      title: state.selectedPeriod == SalesPeriod.today
                          ? context.tr('hourlySalesChart')
                          : context.tr('salesTrendChart'),
                      subtitle: context.tr('salesChartSub'),
                      child: RevenueProfitBarChart(
                        buckets: state.chartBuckets,
                        primaryColor: primaryColor,
                        currency: context.tr('currency'),
                        revenueLabel: context.tr('totalSales'),
                        profitLabel: context.tr('netProfit'),
                        invoicesLabel: context.tr('invoicesCount'),
                        tapBarHint: context.tr('noSalesInPeriod'),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 5. Peak Hours & Time-of-Day Activity Breakdown
                    _buildPeakHoursCard(context, state),
                    const SizedBox(height: 16),

                    // 6. Profit Margin Donut + Inventory Health Card
                    _buildProfitAndInventoryCard(
                        context, state, catalog, primaryColor),
                    const SizedBox(height: 16),

                    // 7. Product Intelligence (Top Selling / Most Profitable / Slow Movers)
                    _buildProductIntelligenceCard(
                        context, state, catalog, primaryColor),
                    const SizedBox(height: 20),

                    // 8. Invoices History Section with Filter Pills
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tr('recentInvoices'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _miniFilterPill(
                              label: context.tr('periodAll'),
                              selected: _invoiceFilter == _InvoiceFilter.all,
                              color: primaryColor,
                              onTap: () => setState(
                                  () => _invoiceFilter = _InvoiceFilter.all),
                            ),
                            const SizedBox(width: 6),
                            _miniFilterPill(
                              label: context.tr('filterActive'),
                              selected: _invoiceFilter == _InvoiceFilter.active,
                              color: const Color(0xFF059669),
                              onTap: () => setState(
                                  () => _invoiceFilter = _InvoiceFilter.active),
                            ),
                            const SizedBox(width: 6),
                            _miniFilterPill(
                              label: context.tr('cancelled'),
                              selected:
                                  _invoiceFilter == _InvoiceFilter.cancelled,
                              color: Colors.red,
                              onTap: () => setState(() =>
                                  _invoiceFilter = _InvoiceFilter.cancelled),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (state.status == SalesStatus.loading &&
                        filteredInvoices.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (filteredInvoices.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 38, horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long,
                                size: 42, color: Colors.grey[300]),
                            const SizedBox(height: 10),
                            Text(
                              context.tr('noSalesInPeriod'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filteredInvoices
                          .map((sale) => _invoiceCard(context, sale)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPeriodSelector(BuildContext context, SalesPeriod selected) {
    final primaryColor = Theme.of(context).primaryColor;
    final options = [
      (SalesPeriod.today, context.tr('periodToday')),
      (SalesPeriod.week, context.tr('periodWeek')),
      (SalesPeriod.month, context.tr('periodMonth')),
      (SalesPeriod.all, context.tr('periodAll')),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = selected == opt.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => context
                  .read<SalesBloc>()
                  .add(ChangeSalesPeriodEvent(opt.$1)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  opt.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.grey[700],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHeroBanner(
      BuildContext context, SalesState state, Color primaryColor) {
    final growth = state.revenueGrowthPercent;
    final isUp = (growth ?? 0) >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            primaryColor,
            Color.lerp(primaryColor, const Color(0xFF0F172A), 0.45)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('totalSales'),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (growth != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isUp ? Colors.greenAccent : Colors.redAccent)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isUp
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 13,
                        color: isUp ? Colors.greenAccent : Colors.redAccent,
                      ),
                      const SizedBox(width: 3),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${growth.abs().toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isUp ? Colors.greenAccent : Colors.redAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.tr('vsPrevious'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${state.totalRevenue.toStringAsFixed(2)} ${context.tr('currency')}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('netProfit'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${state.totalProfit.toStringAsFixed(2)} ${context.tr('currency')}',
                          style: const TextStyle(
                            color: Color(0xFF6EE7B7),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: Colors.white24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('totalCostLabel'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${state.totalCost.toStringAsFixed(2)} ${context.tr('currency')}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${state.profitMarginPercent.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Color(0xFF6EE7B7),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(
      BuildContext context, SalesState state, Color primaryColor) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _kpiTile(
                icon: Icons.receipt_long_outlined,
                color: const Color(0xFF4F46E5),
                label: context.tr('invoicesCount'),
                value: '${state.activeInvoiceCount}',
                footnote: state.cancelledInvoiceCount > 0
                    ? '${state.cancelledInvoiceCount} ${context.tr('cancelled')}'
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiTile(
                icon: Icons.shopping_bag_outlined,
                color: const Color(0xFFEA580C),
                label: context.tr('averageTicket'),
                value:
                    '${state.averageTicket.toStringAsFixed(2)} ${context.tr('currency')}',
                isLtrValue: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _kpiTile(
                icon: Icons.inventory_outlined,
                color: const Color(0xFF0D9488),
                label: context.tr('unitsSoldLabel'),
                value: '${state.totalLineItemsSold}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiTile(
                icon: Icons.swap_vert_rounded,
                color: const Color(0xFF7C3AED),
                label: context.tr('highestLowestLabel'),
                value: state.activeInvoiceCount > 0
                    ? '${state.highestSale.toStringAsFixed(0)} / ${state.lowestSale.toStringAsFixed(0)} ${context.tr('currency')}'
                    : '0 ${context.tr('currency')}',
                isLtrValue: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPeakHoursCard(BuildContext context, SalesState state) {
    final peak = state.peakHour;
    final quiet = state.quietestActiveHour;
    return _buildSectionCard(
      icon: Icons.schedule_rounded,
      iconColor: const Color(0xFFEA580C),
      title: context.tr('peakHoursTitle'),
      subtitle: context.tr('peakHoursSub'),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _highlightPill(
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFEA580C),
                  label: context.tr('peakHourLabel'),
                  value: peak != null ? peak.formattedRange : '--:--',
                  sub: peak != null
                      ? '${peak.revenue.toStringAsFixed(0)} ${context.tr('currency')} (${peak.invoiceCount})'
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _highlightPill(
                  icon: Icons.bedtime_outlined,
                  color: const Color(0xFF64748B),
                  label: context.tr('quietHourLabel'),
                  value: quiet != null ? quiet.formattedRange : '--:--',
                  sub: quiet != null
                      ? '${quiet.revenue.toStringAsFixed(0)} ${context.tr('currency')} (${quiet.invoiceCount})'
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TimeOfDayDistributionBar(
            split: state.timeOfDaySplit,
            morningLabel: context.tr('slotMorning'),
            afternoonLabel: context.tr('slotAfternoon'),
            eveningLabel: context.tr('slotEvening'),
            currency: context.tr('currency'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitAndInventoryCard(
    BuildContext context,
    SalesState state,
    List<Product> catalog,
    Color primaryColor,
  ) {
    final stockRetailValue =
        catalog.fold<double>(0.0, (sum, p) => sum + (p.price * p.stock));
    final stockCostValue =
        catalog.fold<double>(0.0, (sum, p) => sum + (p.costPrice * p.stock));
    final outOfStockCount = catalog.where((p) => p.stock <= 0).length;
    final lowStockCount =
        catalog.where((p) => p.stock > 0 && p.stock <= 5).length;

    return _buildSectionCard(
      icon: Icons.pie_chart_outline_rounded,
      iconColor: const Color(0xFF059669),
      title: context.tr('profitAndStockHealth'),
      subtitle: context.tr('profitAndStockHealthSub'),
      child: Column(
        children: [
          Row(
            children: [
              ProfitDonutChart(
                profitPercent: state.profitMarginPercent,
                centerLabel: context.tr('profitMargin'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stockMetricRow(
                      context.tr('inventoryRetailValue'),
                      '${stockRetailValue.toStringAsFixed(0)} ${context.tr('currency')}',
                      primaryColor,
                    ),
                    const SizedBox(height: 8),
                    _stockMetricRow(
                      context.tr('inventoryCostValue'),
                      '${stockCostValue.toStringAsFixed(0)} ${context.tr('currency')}',
                      Colors.grey[700]!,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _alertBadge(
                          '${context.tr('outOfStock')}: $outOfStockCount',
                          Colors.red,
                        ),
                        _alertBadge(
                          '${context.tr('lowStock')}: $lowStockCount',
                          Colors.orange,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductIntelligenceCard(
    BuildContext context,
    SalesState state,
    List<Product> catalog,
    Color primaryColor,
  ) {
    final List<TopProductStat> items;
    switch (_productTab) {
      case _ProductRankTab.topSelling:
        items = state.topProducts;
        break;
      case _ProductRankTab.mostProfitable:
        items = state.mostProfitableProducts;
        break;
      case _ProductRankTab.slowMoving:
        items = state.slowMovingProducts(catalog);
        break;
    }

    return _buildSectionCard(
      icon: Icons.insights_rounded,
      iconColor: const Color(0xFF7C3AED),
      title: context.tr('productPerformance'),
      subtitle: context.tr('productPerformanceSub'),
      child: Column(
        children: [
          // 3 Ranking Tabs
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _rankTabBtn(
                  label: context.tr('topProducts'),
                  selected: _productTab == _ProductRankTab.topSelling,
                  color: primaryColor,
                  onTap: () =>
                      setState(() => _productTab = _ProductRankTab.topSelling),
                ),
                _rankTabBtn(
                  label: context.tr('mostProfitable'),
                  selected: _productTab == _ProductRankTab.mostProfitable,
                  color: const Color(0xFF059669),
                  onTap: () => setState(
                      () => _productTab = _ProductRankTab.mostProfitable),
                ),
                _rankTabBtn(
                  label: context.tr('slowMovers'),
                  selected: _productTab == _ProductRankTab.slowMoving,
                  color: const Color(0xFFDC2626),
                  onTap: () =>
                      setState(() => _productTab = _ProductRankTab.slowMoving),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                context.tr('noSalesInPeriod'),
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            )
          else
            Column(
              children: List.generate(items.length, (i) {
                final stat = items[i];
                final isSlow = _productTab == _ProductRankTab.slowMoving;
                final barColor = isSlow
                    ? Colors.redAccent
                    : (_productTab == _ProductRankTab.mostProfitable
                        ? const Color(0xFF10B981)
                        : primaryColor);
                final qtyStr = stat.unit == ProductUnit.kg
                    ? '${stat.quantity.toStringAsFixed(2)} ${context.tr('unitKg')}'
                    : '${stat.quantity.round()} ${context.tr('unitPiece')}';

                return Padding(
                  padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: barColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: barColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              stat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  _productTab == _ProductRankTab.mostProfitable
                                      ? '+${stat.profit.toStringAsFixed(2)} ${context.tr('currency')}'
                                      : '${stat.revenue.toStringAsFixed(2)} ${context.tr('currency')}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: barColor,
                                  ),
                                ),
                              ),
                              Text(
                                stat.quantity == 0
                                    ? context.tr('zeroSales')
                                    : '$qtyStr · ${stat.sharePercent.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: stat.quantity == 0
                                      ? Colors.red[400]
                                      : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (stat.sharePercent / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: Colors.grey[100],
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _rankTabBtn({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                    )
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: selected ? color : Colors.grey[600],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _kpiTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    String? footnote,
    bool isLtrValue = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
              if (footnote != null)
                Text(
                  footnote,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Directionality(
              textDirection: isLtrValue
                  ? TextDirection.ltr
                  : Directionality.of(context),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _highlightPill({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    String? sub,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          if (sub != null)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                sub,
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stockMetricRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _alertBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _miniFilterPill({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Colors.grey[300]!,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : Colors.grey[700],
          ),
        ),
      ),
    );
  }

  Widget _invoiceCard(BuildContext context, Sale sale) {
    final primaryColor = Theme.of(context).primaryColor;
    final timeStr = DateFormat('dd/MM · HH:mm').format(sale.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: sale.isCancelled
              ? Colors.red.withValues(alpha: 0.3)
              : Colors.grey[200]!,
        ),
      ),
      child: ListTile(
        onTap: () => _showInvoiceDetail(context, sale),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: sale.isCancelled
                ? Colors.red.shade50
                : primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            '#${sale.invoiceNumber}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: sale.isCancelled ? Colors.red : primaryColor,
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${sale.items.length} ${context.tr('itemsTotal')}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  decoration:
                      sale.isCancelled ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '${sale.totalAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: sale.isCancelled ? Colors.grey : primaryColor,
                  decoration:
                      sale.isCancelled ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                sale.isCreditSale
                    ? '$timeStr · ${context.tr('creditBadge')}: ${sale.customerName}'
                    : timeStr,
                style: TextStyle(
                  fontSize: 12,
                  color: sale.isCreditSale
                      ? const Color(0xFFB45309)
                      : Colors.grey[600],
                  fontWeight: sale.isCreditSale
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
              if (sale.isCancelled)
                Text(
                  context.tr('cancelled'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                )
              else if (sale.totalCost > 0)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '+${sale.netProfit.toStringAsFixed(2)} ${context.tr('currency')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 17 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
