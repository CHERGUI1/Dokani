import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:billing_app/core/widgets/product_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/barcode_lookup_service.dart';

class AddProductPage extends StatefulWidget {
  final String? initialBarcode;

  const AddProductPage({super.key, this.initialBarcode});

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
  Product? _duplicateProduct;

  bool _isLookingUp = false;
  String _imageUrl = '';
  String? _lookupSource;

  bool get _isWeighted => _unit == ProductUnit.kg;

  @override
  void initState() {
    super.initState();
    _barcodeController.addListener(_checkDuplicateBarcode);
    if (widget.initialBarcode != null &&
        widget.initialBarcode!.trim().isNotEmpty) {
      final code = widget.initialBarcode!.trim();
      _barcodeController.text = code;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _duplicateProduct == null) {
          _lookupBarcodeOnline(code);
        }
      });
    }
  }

  void _checkDuplicateBarcode() {
    final code = _barcodeController.text.trim();
    if (code.isEmpty) {
      if (_duplicateProduct != null) {
        setState(() => _duplicateProduct = null);
      }
      return;
    }

    final products = context.read<ProductBloc>().state.products;
    final match =
        products.where((p) => p.barcode.trim() == code).firstOrNull;
    if (match != _duplicateProduct) {
      setState(() => _duplicateProduct = match);
    }
  }

  Future<void> _lookupBarcodeOnline(String barcode,
      {bool userTriggered = false}) async {
    final code = barcode.trim();
    if (code.length < 6 || _duplicateProduct != null) return;

    setState(() {
      _isLookingUp = true;
      _lookupSource = null;
    });

    final result = await BarcodeLookupService.lookup(
      code,
      preferArabic: context.loc.isArabic,
    );

    if (!mounted) return;
    setState(() {
      _isLookingUp = false;
      if (result != null) {
        if (_nameController.text.trim().isEmpty || userTriggered) {
          _nameController.text = result.name;
        }
        if (result.imageUrl.isNotEmpty) {
          _imageUrl = result.imageUrl;
        }
        _lookupSource = result.source;
      }
    });

    if (userTriggered && result == null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('onlineLookupNotFound')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  void dispose() {
    _barcodeController.removeListener(_checkDuplicateBarcode);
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
      final code = result.trim();
      _barcodeController.text = code;
      if (_duplicateProduct == null) {
        _lookupBarcodeOnline(code);
      }
    }
  }

  Future<void> _openOnlineNameSearch() async {
    final selected = await showModalBottomSheet<BarcodeLookupResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OnlineNameSearchSheet(
        initialQuery: _nameController.text.trim(),
        preferArabic: context.loc.isArabic,
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _nameController.text = selected.name;
        if (selected.imageUrl.isNotEmpty) {
          _imageUrl = selected.imageUrl;
        }
        _lookupSource = selected.source;
        if (_barcodeController.text.trim().isEmpty &&
            selected.barcode.isNotEmpty) {
          _barcodeController.text = selected.barcode;
        }
      });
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
          setState(() => _duplicateProduct = existingProduct);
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
        imageUrl: _imageUrl,
      );

      context.read<ProductBloc>().add(AddProduct(product));
      context.pop(product);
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

                // Optional Barcode + Online Auto-Fill + Scanner
                InputLabel(text: context.tr('barcodeOptionalLabel')),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _barcodeController,
                        decoration: InputDecoration(
                          hintText: context.tr('barcodeOptionalHint'),
                          suffixIcon: _barcodeController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _barcodeController.clear();
                                    setState(() {
                                      _imageUrl = '';
                                      _lookupSource = null;
                                    });
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: _isLookingUp
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF059669),
                                ),
                              )
                            : const Icon(Icons.auto_awesome_rounded,
                                color: Color(0xFF059669)),
                        tooltip: context.tr('autoFillOnline'),
                        onPressed: _isLookingUp
                            ? null
                            : () => _lookupBarcodeOnline(
                                  _barcodeController.text,
                                  userTriggered: true,
                                ),
                        padding: const EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                  _isLookingUp
                      ? context.tr('searchingOnlineCatalog')
                      : context.tr('autoFillHint'),
                  style: TextStyle(
                      fontSize: 12,
                      color: _isLookingUp
                          ? const Color(0xFF059669)
                          : primaryColor.withValues(alpha: 0.8)),
                ),

                // Instant Duplicate Barcode Detection Banner
                if (_duplicateProduct != null) ...[
                  const SizedBox(height: 12),
                  _buildDuplicateBanner(context, _duplicateProduct!),
                ],

                // Auto-filled Image & Source Preview
                if (_imageUrl.isNotEmpty || _lookupSource != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (_imageUrl.isNotEmpty) ...[
                          ProductThumbnail(imageUrl: _imageUrl, size: 54),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('autoFilledSuccess'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF047857),
                                ),
                              ),
                              if (_lookupSource != null)
                                Text(
                                  _lookupSource!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_imageUrl.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close,
                                size: 18, color: Colors.grey),
                            tooltip: context.tr('removeImage'),
                            onPressed: () => setState(() => _imageUrl = ''),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),

                // Product Name + Online Search by Name Button
                InputLabel(text: context.tr('productNameLabel')),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText: context.tr('productNameHint'),
                        ),
                        textCapitalization: TextCapitalization.words,
                        validator:
                            AppValidators.required(context.tr('required')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.travel_explore_rounded,
                            color: Color(0xFF059669)),
                        tooltip: context.tr('searchOnlineByName'),
                        onPressed: _openOnlineNameSearch,
                        padding: const EdgeInsets.all(14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('searchOnlineByNameHint'),
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const SizedBox(height: 20),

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
        onPressed: _duplicateProduct != null ? null : _submit,
        icon: Icons.add_circle,
        label: context.tr('addProduct'),
      ),
    );
  }

  Widget _buildDuplicateBanner(BuildContext context, Product existing) {
    final stockStr = existing.isWeighted
        ? '${existing.formatQuantity(existing.stock)} ${context.tr('unitKg')}'
        : existing.formatQuantity(existing.stock);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade400, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  color: Colors.amber.shade900, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('duplicateDetectedTitle'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${existing.name} · ${existing.price.toStringAsFixed(2)} ${context.tr('currency')} · ${context.tr('inStock')}: $stockStr',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB45309),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 17),
                  label: Text(
                    context.tr('editExistingProduct'),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    context.pushReplacement(
                      '/products/edit/${existing.id}',
                      extra: existing,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB45309),
                  side: BorderSide(color: Colors.amber.shade700),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner, size: 17),
                label: Text(
                  context.tr('scanAnother'),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  _barcodeController.clear();
                  _scanBarcode();
                },
              ),
            ],
          ),
        ],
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

class _OnlineNameSearchSheet extends StatefulWidget {
  final String initialQuery;
  final bool preferArabic;

  const _OnlineNameSearchSheet({
    required this.initialQuery,
    required this.preferArabic,
  });

  @override
  State<_OnlineNameSearchSheet> createState() => _OnlineNameSearchSheetState();
}

class _OnlineNameSearchSheetState extends State<_OnlineNameSearchSheet> {
  late final TextEditingController _queryController;
  List<BarcodeLookupResult> _results = const [];
  bool _loading = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.trim().length >= 2) {
      _runSearch();
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final q = _queryController.text.trim();
    if (q.length < 2) return;
    setState(() {
      _loading = true;
      _hasSearched = true;
    });
    final found = await BarcodeLookupService.searchByName(
      q,
      preferArabic: widget.preferArabic,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _results = found;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.travel_explore_rounded,
                    color: Color(0xFF059669)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('searchOnlineByName'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    autofocus: widget.initialQuery.trim().length < 2,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: InputDecoration(
                      hintText: context.tr('onlineNameSearchFieldHint'),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _loading ? null : _runSearch,
                  child: Text(
                    context.tr('searchBtn'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _hasSearched
                                ? context.tr('onlineLookupNotFound')
                                : context.tr('searchOnlineByNameHint'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = _results[idx];
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[200]!),
                            ),
                            child: ListTile(
                              onTap: () => Navigator.pop(context, item),
                              leading: item.imageUrl.isNotEmpty
                                  ? ProductThumbnail(
                                      imageUrl: item.imageUrl,
                                      size: 48,
                                    )
                                  : Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[100],
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(Icons.inventory_2_outlined,
                                          color: Colors.grey[400]),
                                    ),
                              title: Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  item.barcode.isNotEmpty
                                      ? '${item.source} · ${item.barcode}'
                                      : item.source,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                              trailing: Icon(Icons.check_circle_outline,
                                  color: primaryColor),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
