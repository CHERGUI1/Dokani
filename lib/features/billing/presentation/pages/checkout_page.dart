import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../credit/domain/entities/credit_customer.dart';
import '../../../credit/presentation/bloc/credit_bloc.dart';
import '../../../credit/presentation/bloc/credit_event.dart';
import '../../../credit/presentation/bloc/credit_state.dart';
import '../../../product/presentation/bloc/product_bloc.dart';
import '../../../sales/presentation/bloc/sales_bloc.dart';
import '../../../sales/presentation/bloc/sales_event.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../bloc/billing_bloc.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final TextEditingController _paidController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();

  double _amountPaid = 0.0;
  double _discountInput = 0.0;
  bool _isDiscountPercent = false; // false = DH, true = %

  // Collapsible panels to keep checkout clean & uncluttered
  bool _showDiscountPanel = false;
  bool _showChangePanel = false;

  @override
  void dispose() {
    _paidController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  double _computeDiscountAmount(double subtotal) {
    if (_discountInput <= 0 || subtotal <= 0) return 0.0;
    if (_isDiscountPercent) {
      final pct = _discountInput.clamp(0.0, 100.0);
      return (subtotal * pct / 100.0).clamp(0.0, subtotal);
    }
    return _discountInput.clamp(0.0, subtotal);
  }

  void _setAmountPaid(double amount) {
    setState(() {
      _amountPaid = amount;
      _paidController.text = amount == amount.roundToDouble()
          ? amount.toStringAsFixed(0)
          : amount.toStringAsFixed(2);
    });
  }

  void _setDiscount(double value, {required bool isPercent}) {
    setState(() {
      _isDiscountPercent = isPercent;
      _discountInput = value;
      _discountController.text = value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(2);
    });
  }

  void _clearDiscount() {
    setState(() {
      _discountInput = 0.0;
      _discountController.clear();
    });
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5E5EA);
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('checkout'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => _goBack(context),
        ),
      ),
      body: BlocConsumer<BillingBloc, BillingState>(
        listenWhen: (previous, current) =>
            (previous.saleSuccess != current.saleSuccess &&
                current.saleSuccess) ||
            (previous.errorVersion != current.errorVersion &&
                current.error != null &&
                !current.saleSuccess),
        listener: (context, state) {
          if (state.saleSuccess) {
            context.read<ProductBloc>().add(LoadProducts());
            context.read<SalesBloc>().add(LoadSalesEvent());
            context.read<CreditBloc>().add(LoadCreditsEvent());
            context.read<BillingBloc>().add(ResetSaleStatusEvent());

            final hasPrintWarning = state.error == 'printFailedStockSaved';
            final message = state.printSuccess
                ? context.tr('printedSuccess')
                : (hasPrintWarning
                    ? context.tr('printFailedStockSaved')
                    : context.tr('saleSuccess'));

            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor:
                      hasPrintWarning ? Colors.orange : Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );

            Future.delayed(const Duration(milliseconds: 450), () {
              if (context.mounted) {
                _goBack(context);
              }
            });
          } else if (state.error != null &&
              state.error != 'stockWarning' &&
              state.error != 'outOfStockWarning') {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(context.tr(state.error!)),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
        builder: (context, billingState) {
          final subtotal = billingState.totalAmount;
          final discountAmount = _computeDiscountAmount(subtotal);
          final finalTotal = (subtotal - discountAmount).clamp(0.0, subtotal);
          final change = _amountPaid - finalTotal;

          return BlocBuilder<ShopBloc, ShopState>(
            builder: (context, shopState) {
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Column(
                        children: [
                          // 1. Receipt Table
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderColor),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Table(
                                columnWidths: const {
                                  0: FlexColumnWidth(2.2),
                                  1: FlexColumnWidth(1.2),
                                  2: FlexColumnWidth(1.3),
                                },
                                border: const TableBorder(
                                  horizontalInside:
                                      BorderSide(color: borderColor),
                                  bottom: BorderSide(color: borderColor),
                                ),
                                children: [
                                  TableRow(
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF8FAFC),
                                      border: Border(
                                        bottom:
                                            BorderSide(color: borderColor),
                                      ),
                                    ),
                                    children: [
                                      _buildHeaderCell(
                                          context.tr('productName'),
                                          TextAlign.start),
                                      _buildHeaderCell(context.tr('price'),
                                          TextAlign.end),
                                      _buildHeaderCell(context.tr('total'),
                                          TextAlign.end),
                                    ],
                                  ),
                                  ...billingState.cartItems.map((item) {
                                    return TableRow(
                                      children: [
                                        _buildDataCell(
                                          '${item.formattedQuantity()} × ${item.product.name}',
                                          TextAlign.start,
                                        ),
                                        _buildDataCell(
                                          '${item.product.price.toStringAsFixed(2)} ${context.tr('currency')}',
                                          TextAlign.end,
                                          isSubtitle: true,
                                        ),
                                        _buildDataCell(
                                          '${item.total.toStringAsFixed(2)} ${context.tr('currency')}',
                                          TextAlign.end,
                                          isBold: true,
                                        ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 2. Clean 2-Button Collapsible Toolbar (Remise + Change Calculator)
                          Row(
                            children: [
                              Expanded(
                                child: _toolToggleButton(
                                  icon: Icons.discount_outlined,
                                  label: discountAmount > 0
                                      ? '${context.tr('discount')} (-${discountAmount.toStringAsFixed(2)})'
                                      : context.tr('discount'),
                                  isActive:
                                      _showDiscountPanel || discountAmount > 0,
                                  activeColor: const Color(0xFFDC2626),
                                  onTap: () => setState(() {
                                    _showDiscountPanel = !_showDiscountPanel;
                                    if (_showDiscountPanel) {
                                      _showChangePanel = false;
                                    }
                                  }),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _toolToggleButton(
                                  icon: Icons.calculate_outlined,
                                  label: _amountPaid > 0 && change >= 0
                                      ? '${context.tr('changeToReturn')}: ${change.toStringAsFixed(0)}'
                                      : context.tr('changeCalculator'),
                                  isActive:
                                      _showChangePanel || _amountPaid > 0,
                                  activeColor: primaryColor,
                                  onTap: () => setState(() {
                                    _showChangePanel = !_showChangePanel;
                                    if (_showChangePanel) {
                                      _showDiscountPanel = false;
                                    }
                                  }),
                                ),
                              ),
                            ],
                          ),

                          // 3. Collapsible Discount (Remise) Panel
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 220),
                            crossFadeState: _showDiscountPanel
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            secondChild: const SizedBox.shrink(),
                            firstChild: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _buildDiscountCard(
                                  context, subtotal, discountAmount),
                            ),
                          ),

                          // 4. Collapsible Change Calculator Panel
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 220),
                            crossFadeState: _showChangePanel
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            secondChild: const SizedBox.shrink(),
                            firstChild: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _buildChangeCard(
                                  context, finalTotal, change, primaryColor),
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Summary & Confirm Bar
                  SafeArea(
                    top: false,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 10,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                            child: Column(
                              children: [
                                if (discountAmount > 0) ...[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.tr('subtotal'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          '${subtotal.toStringAsFixed(2)} ${context.tr('currency')}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey[500],
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.tr('discount'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFDC2626),
                                        ),
                                      ),
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          '-${discountAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                ],
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      context.tr('grandTotal'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey[600],
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        '${finalTotal.toStringAsFixed(2)} ${context.tr('currency')}',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: -0.5,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Column(
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(50),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 2,
                                  ),
                                  onPressed: (billingState.isProcessing ||
                                          billingState.cartItems.isEmpty)
                                      ? null
                                      : () => _submitSale(
                                            context,
                                            withPrint: true,
                                            discountAmount: discountAmount,
                                            shopState: shopState,
                                          ),
                                  icon: billingState.isPrinting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.print, size: 20),
                                  label: Text(
                                    context.tr('confirmAndPrint'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: primaryColor,
                                    side: BorderSide(
                                      color:
                                          primaryColor.withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
                                    minimumSize: const Size.fromHeight(46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: (billingState.isProcessing ||
                                          billingState.cartItems.isEmpty)
                                      ? null
                                      : () => _submitSale(
                                            context,
                                            withPrint: false,
                                            discountAmount: discountAmount,
                                            shopState: shopState,
                                          ),
                                  icon: (billingState.isProcessing &&
                                          !billingState.isPrinting)
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: primaryColor,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline,
                                          size: 20,
                                        ),
                                  label: Text(
                                    context.tr('confirmSaleOnly'),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFB45309),
                                    side: BorderSide(
                                      color: const Color(0xFFB45309)
                                          .withValues(alpha: 0.55),
                                      width: 1.5,
                                    ),
                                    minimumSize: const Size.fromHeight(46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: (billingState.isProcessing ||
                                          billingState.cartItems.isEmpty)
                                      ? null
                                      : () => _openCreditCheckoutSheet(
                                            context,
                                            finalTotal: finalTotal,
                                            discountAmount: discountAmount,
                                          ),
                                  icon: const Icon(
                                    Icons.menu_book_rounded,
                                    size: 19,
                                  ),
                                  label: Text(
                                    context.tr('recordAsCredit'),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _toolToggleButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? activeColor.withValues(alpha: 0.1) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? activeColor : const Color(0xFFE5E5EA),
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 17, color: isActive ? activeColor : Colors.grey[700]),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isActive ? activeColor : Colors.grey[800],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiscountCard(
      BuildContext context, double subtotal, double discountAmount) {
    const discountColor = Color(0xFFDC2626);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: discountColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _discountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (val) {
                    setState(() {
                      _discountInput = AppValidators.parsePrice(val) ?? 0.0;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: context.tr('discountLabel'),
                    hintText: '0',
                    suffixText: _isDiscountPercent
                        ? '%'
                        : context.tr('currency'),
                    suffixIcon: _discountInput > 0
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: _clearDiscount,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // DH / % Mode Toggle
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _modeBtn(
                      label: context.tr('currency'),
                      selected: !_isDiscountPercent,
                      color: discountColor,
                      onTap: () => setState(() => _isDiscountPercent = false),
                    ),
                    _modeBtn(
                      label: '%',
                      selected: _isDiscountPercent,
                      color: discountColor,
                      onTap: () => setState(() => _isDiscountPercent = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _isDiscountPercent
                ? [
                    for (final pct in const [5.0, 10.0, 15.0, 20.0])
                      _cashChip(
                        '${pct.toInt()}%',
                        () => _setDiscount(pct, isPercent: true),
                        discountColor,
                      ),
                  ]
                : [
                    for (final dh in const [2.0, 5.0, 10.0, 20.0, 50.0])
                      _cashChip(
                        '${dh.toInt()} DH',
                        () => _setDiscount(dh, isPercent: false),
                        discountColor,
                      ),
                  ],
          ),
          if (discountAmount > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${context.tr('discount')}: -${discountAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: discountColor,
                  ),
                ),
                TextButton(
                  onPressed: _clearDiscount,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    context.tr('removeDiscount'),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChangeCard(
    BuildContext context,
    double finalTotal,
    double change,
    Color primaryColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _paidController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            onChanged: (val) {
              setState(() {
                _amountPaid = AppValidators.parsePrice(val) ?? 0.0;
              });
            },
            decoration: InputDecoration(
              labelText: context.tr('amountReceived'),
              hintText: finalTotal.toStringAsFixed(2),
              prefixText: '${context.tr('currency')} ',
              suffixIcon: _amountPaid > 0
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _paidController.clear();
                        setState(() => _amountPaid = 0.0);
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _cashChip(
                context.tr('exactAmount'),
                () => _setAmountPaid(finalTotal),
                primaryColor,
              ),
              for (final bill in const [10.0, 20.0, 50.0, 100.0, 200.0])
                _cashChip(
                  '${bill.toInt()} DH',
                  () => _setAmountPaid(bill),
                  Colors.grey[700]!,
                ),
            ],
          ),
          if (_amountPaid > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: change >= 0
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: change >= 0
                      ? Colors.green.shade200
                      : Colors.orange.shade200,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    change >= 0
                        ? context.tr('changeToReturn')
                        : context.tr('remainingAmount'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: change >= 0
                          ? Colors.green.shade800
                          : Colors.orange.shade900,
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${change.abs().toStringAsFixed(2)} ${context.tr('currency')}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: change >= 0
                            ? Colors.green.shade800
                            : Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _modeBtn({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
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

  Widget _cashChip(String label, VoidCallback onTap, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }

  Future<void> _openCreditCheckoutSheet(
    BuildContext context, {
    required double finalTotal,
    required double discountAmount,
  }) async {
    context.read<CreditBloc>().add(LoadCreditsEvent());
    final res = await showModalBottomSheet<
        ({CreditCustomer customer, double advancePaid})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreditCheckoutSheet(invoiceTotal: finalTotal),
    );
    if (res != null && context.mounted) {
      context.read<BillingBloc>().add(
            ConfirmSaleEvent(
              withPrint: false,
              discountAmount: discountAmount,
              amountPaid: res.advancePaid,
              creditCustomerId: res.customer.id,
              creditCustomerName: res.customer.name,
            ),
          );
    }
  }

  void _submitSale(
    BuildContext context, {
    required bool withPrint,
    required double discountAmount,
    required ShopState shopState,
  }) {
    final labels = ReceiptLabels(
      item: context.tr('receiptItem'),
      price: context.tr('receiptPrice'),
      total: context.tr('receiptTotal'),
      grandTotal: context.tr('receiptGrandTotal'),
      currency: context.tr('currency'),
      isRtl: context.loc.isArabic,
      invoicePrefix: context.tr('invoice'),
      discountLabel: context.tr('discount'),
      paidLabel: context.tr('amountReceived'),
      changeLabel: context.tr('changeToReturn'),
    );

    if (withPrint && shopState is ShopLoaded) {
      context.read<BillingBloc>().add(
            ConfirmSaleEvent(
              withPrint: true,
              discountAmount: discountAmount,
              amountPaid: _amountPaid,
              shopName: shopState.shop.name,
              address1: shopState.shop.addressLine1,
              address2: shopState.shop.addressLine2,
              phone: shopState.shop.phoneNumber,
              footer: shopState.shop.footerText,
              receiptLabels: labels,
            ),
          );
    } else {
      context.read<BillingBloc>().add(
            ConfirmSaleEvent(
              withPrint: withPrint,
              discountAmount: discountAmount,
              amountPaid: _amountPaid,
              receiptLabels: withPrint ? labels : null,
            ),
          );
    }
  }

  Widget _buildHeaderCell(String text, TextAlign align) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text,
        textAlign: align,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildDataCell(
    String text,
    TextAlign align, {
    bool isBold = false,
    bool isSubtitle = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: isSubtitle ? 12 : 13,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          color: isSubtitle ? Colors.grey[600] : Colors.black87,
        ),
      ),
    );
  }
}

class _CreditCheckoutSheet extends StatefulWidget {
  final double invoiceTotal;

  const _CreditCheckoutSheet({required this.invoiceTotal});

  @override
  State<_CreditCheckoutSheet> createState() => _CreditCheckoutSheetState();
}

class _CreditCheckoutSheetState extends State<_CreditCheckoutSheet> {
  final _searchController = TextEditingController();
  final _advanceController = TextEditingController();
  final _newNameController = TextEditingController();
  final _newPhoneController = TextEditingController();

  String _query = '';
  CreditCustomer? _selectedCustomer;
  double _advancePaid = 0.0;
  bool _creatingNew = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _advanceController.dispose();
    _newNameController.dispose();
    _newPhoneController.dispose();
    super.dispose();
  }

  Future<void> _createNewCustomerAndSelect() async {
    final name = _newNameController.text.trim();
    if (name.isEmpty) return;
    final repo = context.read<CreditBloc>().repository;
    final res = await repo.addCustomer(
      name: name,
      phone: _newPhoneController.text.trim(),
    );
    res.fold((_) {}, (created) {
      if (mounted) {
        context.read<CreditBloc>().add(LoadCreditsEvent());
        setState(() {
          _selectedCustomer = created;
          _creatingNew = false;
          _newNameController.clear();
          _newPhoneController.clear();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const amber = Color(0xFFB45309);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final remainingCredit =
        (widget.invoiceTotal - _advancePaid).clamp(0.0, widget.invoiceTotal);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr('selectCreditCustomer'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _creatingNew = !_creatingNew),
                    icon: Icon(
                      _creatingNew ? Icons.close : Icons.person_add_alt_1,
                      size: 17,
                      color: amber,
                    ),
                    label: Text(
                      _creatingNew
                          ? context.tr('cancel')
                          : context.tr('addCustomer'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: amber,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Inline quick add customer form
              if (_creatingNew) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: amber.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _newNameController,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: context.tr('customerNameLabel'),
                          hintText: context.tr('customerNameHint'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _newPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: context.tr('customerPhoneLabel'),
                          hintText: '0612345678',
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: amber,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _createNewCustomerAndSelect,
                          child: Text(context.tr('save')),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ] else ...[
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: context.tr('searchCustomerHint'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: BlocBuilder<CreditBloc, CreditState>(
                    builder: (context, creditState) {
                      final filtered = creditState.customers.where((c) {
                        if (_query.isEmpty) return true;
                        return c.name.toLowerCase().contains(_query) ||
                            c.phone.toLowerCase().contains(_query);
                      }).toList();

                      if (filtered.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Center(
                            child: Text(
                              context.tr('noCreditCustomers'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey[600]),
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final c = filtered[idx];
                          final isSelected = _selectedCustomer?.id == c.id;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _selectedCustomer = c),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFFBEB)
                                    : Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? amber
                                      : Colors.grey[200]!,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle
                                        : Icons.person_outline,
                                    color: isSelected
                                        ? amber
                                        : Colors.grey[500],
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        if (c.phone.isNotEmpty)
                                          Text(
                                            c.phone,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      '${c.balance.toStringAsFixed(2)} ${context.tr('currency')}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: c.balance > 0
                                            ? const Color(0xFFDC2626)
                                            : Colors.green[700],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 12),
              // Optional Advance Paid Right Now
              TextField(
                controller: _advanceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (val) {
                  setState(() {
                    _advancePaid = (AppValidators.parsePrice(val) ?? 0.0)
                        .clamp(0.0, widget.invoiceTotal);
                  });
                },
                decoration: InputDecoration(
                  labelText: context.tr('advancePaidOptional'),
                  hintText: '0.00',
                  prefixText: '${context.tr('currency')} ',
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tr('debtToRecord'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: amber,
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${remainingCredit.toStringAsFixed(2)} ${context.tr('currency')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: amber,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: amber,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 19),
                label: Text(
                  context.tr('confirmCreditSale'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
                onPressed: _selectedCustomer == null
                    ? null
                    : () => Navigator.pop(
                          context,
                          (
                            customer: _selectedCustomer!,
                            advancePaid: _advancePaid,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
