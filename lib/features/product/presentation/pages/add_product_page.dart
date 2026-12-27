import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _stockController = TextEditingController();

  String _unit = ProductUnit.piece;
  bool _isQuickItem = false;

  bool get _isWeighted => _unit == ProductUnit.kg;

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final result = await context.push<String>('/scanner');
    if (result != null && result.trim().isNotEmpty && mounted) {
      _barcodeController.text = result.trim();
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final barcode = _barcodeController.text.trim();
      final name = _nameController.text.trim();
      final price = AppValidators.parsePrice(_priceController.text)!;
      final costPrice = _costPriceController.text.trim().isEmpty
          ? 0.0
          : (AppValidators.parsePrice(_costPriceController.text) ?? 0.0);
      final stock = AppValidators.parsePrice(_stockController.text) ?? 0.0;

      if (barcode.isNotEmpty) {
        final productState = context.read<ProductBloc>().state;
        final existingProduct = productState.products
            .where((p) => p.barcode.trim() == barcode)
            .firstOrNull;

        if (existingProduct != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(context.tr('barcodeAlreadyExists')),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }
      }

      final product = Product(
        id: const Uuid().v4(),
        name: name,
        barcode: barcode,
        price: price,
        costPrice: costPrice,
        stock: _isWeighted ? stock : stock.roundToDouble(),
        unit: _unit,
        isQuickItem: _isQuickItem,
      );

      context.read<ProductBloc>().add(AddProduct(product));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.tr('addProduct'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Unit Selector (Piece vs Kg)
                InputLabel(text: context.tr('unitTypeLabel')),
                Row(
                  children: [
                    Expanded(
                      child: _unitCard(
                        icon: Icons.inventory_2_outlined,
                        label: context.tr('unitPiece'),
                        selected: !_isWeighted,
                        color: primaryColor,
                        onTap: () =>
                            setState(() => _unit = ProductUnit.piece),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _unitCard(
                        icon: Icons.scale_outlined,
                        label: context.tr('unitKg'),
                        selected: _isWeighted,
                        color: primaryColor,
                        onTap: () => setState(() {
                          _unit = ProductUnit.kg;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Optional Barcode
                InputLabel(text: context.tr('barcodeOptionalLabel')),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _barcodeController,
                        decoration: InputDecoration(
                          hintText: context.tr('barcodeOptionalHint'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: Icon(Icons.qr_code_scanner, color: primaryColor),
                        onPressed: _scanBarcode,
                        padding: const EdgeInsets.all(14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('tapToScan'),
                  style: TextStyle(
                      fontSize: 12,
                      color: primaryColor.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 22),

                // Product Name
                InputLabel(text: context.tr('productNameLabel')),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: context.tr('productNameHint'),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: AppValidators.required(context.tr('required')),
                ),
                const SizedBox(height: 22),

                // Selling Price
                InputLabel(
                  text: _isWeighted
                      ? context.tr('pricePerKgLabel')
                      : context.tr('priceLabel'),
                ),
                TextFormField(
                  controller: _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixText: '${context.tr('currency')} ',
                    prefixStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  validator: AppValidators.price(
                    requiredMessage: context.tr('priceRequired'),
                    invalidMessage: context.tr('priceInvalid'),
                    negativeMessage: context.tr('priceNegative'),
                  ),
                ),
                const SizedBox(height: 22),

                // Cost / Purchase Price (Optional, for Profit Analytics)
                InputLabel(
                  text: _isWeighted
                      ? context.tr('costPricePerKgLabel')
                      : context.tr('costPriceLabel'),
                ),
                TextFormField(
                  controller: _costPriceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixText: '${context.tr('currency')} ',
                    prefixStyle: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  validator: AppValidators.optionalPrice(
                    invalidMessage: context.tr('priceInvalid'),
                    negativeMessage: context.tr('priceNegative'),
                  ),
                ),
                const SizedBox(height: 22),

                // Stock
                InputLabel(text: context.tr('stockLabel')),
                TextFormField(
                  controller: _stockController,
                  keyboardType: TextInputType.numberWithOptions(
                      decimal: _isWeighted),
                  decoration: InputDecoration(
                    hintText: _isWeighted
                        ? context.tr('stockKgHint')
                        : context.tr('stockHint'),
                    suffixText: _isWeighted ? context.tr('unitKg') : null,
                    prefixIcon: Icon(Icons.inventory_2_outlined,
                        color: primaryColor, size: 20),
                  ),
                  validator: AppValidators.stock(
                    requiredMessage: context.tr('required'),
                    invalidMessage: context.tr('stockInvalid'),
                    allowDecimal: _isWeighted,
                  ),
                ),
                const SizedBox(height: 18),

                // Quick Sell Pin Toggle
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: SwitchListTile(
                    value: _isQuickItem,
                    activeThumbColor: primaryColor,
                    title: Text(
                      context.tr('pinToQuickBar'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      context.tr('pinToQuickBarSub'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    onChanged: (val) => setState(() => _isQuickItem = val),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: PrimaryButton(
        onPressed: _submit,
        icon: Icons.add_circle,
        label: context.tr('addProduct'),
      ),
    );
  }

  Widget _unitCard({
    required IconData icon,
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : Colors.grey[300]!,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? color : Colors.grey[600], size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: selected ? color : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
