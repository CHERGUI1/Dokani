import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:billing_app/core/widgets/product_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';

class EditProductPage extends StatefulWidget {
  final Product product;
  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _barcodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _stockController;
  late String _unit;
  late bool _isQuickItem;
  late String _imageUrl;

  bool get _isWeighted => _unit == ProductUnit.kg;

  @override
  void initState() {
    super.initState();
    _unit = widget.product.unit;
    _isQuickItem = widget.product.isQuickItem;
    _imageUrl = widget.product.imageUrl;
    _barcodeController = TextEditingController(text: widget.product.barcode);
    _nameController = TextEditingController(text: widget.product.name);
    _priceController =
        TextEditingController(text: widget.product.price.toStringAsFixed(2));
    _costPriceController = TextEditingController(
      text: widget.product.costPrice > 0
          ? widget.product.costPrice.toStringAsFixed(2)
          : '',
    );
    _stockController = TextEditingController(
      text: widget.product.formatQuantity(widget.product.stock),
    );
  }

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
        final duplicate = productState.products.any(
          (p) => p.id != widget.product.id && p.barcode.trim() == barcode,
        );

        if (duplicate) {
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

      final updatedProduct = Product(
        id: widget.product.id,
        name: name,
        barcode: barcode,
        price: price,
        costPrice: costPrice,
        stock: _isWeighted ? stock : stock.roundToDouble(),
        unit: _unit,
        isQuickItem: _isQuickItem,
        imageUrl: _imageUrl,
      );

      context.read<ProductBloc>().add(UpdateProduct(updatedProduct));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.tr('editProduct'),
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
                InputLabel(text: context.tr('unitTypeLabel')),
                if (_imageUrl.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        ProductThumbnail(
                          productId: widget.product.id,
                          imageUrl: _imageUrl,
                          size: 64,
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () => setState(() => _imageUrl = ''),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 18),
                          label: Text(
                            context.tr('removeImage'),
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                        onTap: () => setState(() => _unit = ProductUnit.kg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                InputLabel(text: context.tr('barcodeOptionalLabel')),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _barcodeController,
                        style: const TextStyle(fontFamily: 'monospace'),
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
                const SizedBox(height: 22),

                InputLabel(text: context.tr('productNameLabel')),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  validator: AppValidators.required(context.tr('required')),
                ),
                const SizedBox(height: 22),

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
        icon: Icons.save,
        label: context.tr('saveChanges'),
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
