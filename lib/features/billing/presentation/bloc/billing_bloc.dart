import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/cart_item.dart';
import 'package:billing_app/features/audit_log/data/repositories/audit_log_repository.dart';
import 'package:billing_app/features/audit_log/domain/entities/audit_log_entry.dart';
import 'package:billing_app/features/credit/domain/repositories/credit_repository.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';
import 'package:billing_app/features/product/domain/usecases/product_usecases.dart';
import 'package:billing_app/features/sales/domain/entities/sale.dart';
import 'package:billing_app/features/sales/domain/usecases/sales_usecases.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/data/hive_database.dart';

part 'billing_event.dart';
part 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  final GetProductByBarcodeUseCase getProductByBarcodeUseCase;
  final GetProductByIdUseCase getProductByIdUseCase;
  final UpdateProductUseCase updateProductUseCase;
  final SaveSaleUseCase saveSaleUseCase;
  final CreditRepository? creditRepository;
  final AuditLogRepository? auditLogRepository;

  BillingBloc({
    required this.getProductByBarcodeUseCase,
    required this.getProductByIdUseCase,
    required this.updateProductUseCase,
    required this.saveSaleUseCase,
    this.creditRepository,
    this.auditLogRepository,
  }) : super(const BillingState()) {
    on<ScanBarcodeEvent>(_onScanBarcode);
    on<AddProductToCartEvent>(_onAddProductToCart);
    on<AddQuickAmountSaleEvent>(_onAddQuickAmountSale);
    on<RemoveProductFromCartEvent>(_onRemoveProductFromCart);
    on<UpdateQuantityEvent>(_onUpdateQuantity);
    on<ClearCartEvent>(_onClearCart);
    on<ResetSaleStatusEvent>(_onResetSaleStatus);
    on<ClearPendingWeightedProductEvent>(_onClearPendingWeighted);
    on<ConfirmSaleEvent>(_onConfirmSale);
  }

  Future<void> _onScanBarcode(
      ScanBarcodeEvent event, Emitter<BillingState> emit) async {
    final cleaned = event.barcode.trim();
    if (cleaned.isEmpty) return;

    final result = await getProductByBarcodeUseCase(cleaned);
    result.fold(
      (_) => emit(state.copyWith(
        error: 'barcodeNotFound:$cleaned',
        errorVersion: state.errorVersion + 1,
      )),
      (product) {
        if (product.isWeighted) {
          emit(state.copyWith(
            pendingWeightedProduct: product,
            pendingWeightedVersion: state.pendingWeightedVersion + 1,
            clearError: true,
          ));
        } else {
          add(AddProductToCartEvent(product));
        }
      },
    );
  }

  void _onAddProductToCart(
      AddProductToCartEvent event, Emitter<BillingState> emit) {
    if (event.quantity <= 0) return;

    final existingIndex = state.cartItems.indexWhere(
      (item) => !item.isQuickAmount && item.product.id == event.product.id,
    );

    final newQuantityInCart = existingIndex >= 0
        ? state.cartItems[existingIndex].quantity + event.quantity
        : event.quantity;

    String? warning;
    if (event.product.stock <= 0) {
      warning = 'outOfStockWarning';
    } else if (newQuantityInCart > event.product.stock) {
      warning = 'stockWarning';
    }

    final updatedItems = List<CartItem>.from(state.cartItems);
    if (existingIndex >= 0) {
      updatedItems[existingIndex] = CartItem(
        product: event.product,
        quantity: newQuantityInCart,
      );
    } else {
      updatedItems.add(CartItem(
        product: event.product,
        quantity: event.quantity,
      ));
    }

    emit(state.copyWith(
      cartItems: updatedItems,
      error: warning,
      clearError: warning == null,
      errorVersion:
          warning != null ? state.errorVersion + 1 : state.errorVersion,
      clearPendingWeighted: true,
      saleSuccess: false,
      printSuccess: false,
    ));
  }

  void _onAddQuickAmountSale(
      AddQuickAmountSaleEvent event, Emitter<BillingState> emit) {
    if (event.amount <= 0) return;
    final quickProduct = Product(
      id: 'quick_${const Uuid().v4()}',
      name: event.label.trim(),
      barcode: '',
      price: event.amount,
      costPrice: 0.0,
      stock: 0.0,
      unit: ProductUnit.piece,
    );

    final updatedItems = [
      ...state.cartItems,
      CartItem(product: quickProduct, quantity: 1.0, isQuickAmount: true),
    ];

    emit(state.copyWith(
      cartItems: updatedItems,
      clearError: true,
      saleSuccess: false,
      printSuccess: false,
    ));
  }

  void _onRemoveProductFromCart(
      RemoveProductFromCartEvent event, Emitter<BillingState> emit) {
    final updatedList = state.cartItems
        .where((item) => item.product.id != event.productId)
        .toList();
    emit(state.copyWith(
      cartItems: updatedList,
      clearError: true,
    ));
  }

  void _onUpdateQuantity(
      UpdateQuantityEvent event, Emitter<BillingState> emit) {
    if (event.quantity <= 0) {
      add(RemoveProductFromCartEvent(event.productId));
      return;
    }

    final index = state.cartItems
        .indexWhere((item) => item.product.id == event.productId);
    if (index >= 0) {
      final items = List<CartItem>.from(state.cartItems);
      final target = items[index];
      items[index] = target.copyWith(quantity: event.quantity);

      String? warning;
      if (!target.isQuickAmount) {
        if (target.product.stock <= 0) {
          warning = 'outOfStockWarning';
        } else if (event.quantity > target.product.stock) {
          warning = 'stockWarning';
        }
      }

      emit(state.copyWith(
        cartItems: items,
        error: warning,
        clearError: warning == null,
        errorVersion:
            warning != null ? state.errorVersion + 1 : state.errorVersion,
      ));
    }
  }

  void _onClearCart(ClearCartEvent event, Emitter<BillingState> emit) {
    emit(const BillingState());
  }

  void _onResetSaleStatus(
      ResetSaleStatusEvent event, Emitter<BillingState> emit) {
    emit(state.copyWith(
      saleSuccess: false,
      printSuccess: false,
      clearError: true,
    ));
  }

  void _onClearPendingWeighted(
      ClearPendingWeightedProductEvent event, Emitter<BillingState> emit) {
    emit(state.copyWith(clearPendingWeighted: true));
  }

  Future<void> _onConfirmSale(
      ConfirmSaleEvent event, Emitter<BillingState> emit) async {
    if (state.cartItems.isEmpty || state.isProcessing) return;

    emit(state.copyWith(
      isProcessing: true,
      isPrinting: event.withPrint,
      clearError: true,
      saleSuccess: false,
      printSuccess: false,
    ));

    final soldItems = List<CartItem>.from(state.cartItems);
    final subtotal = state.totalAmount;
    final clampedDiscount = event.discountAmount.clamp(0.0, subtotal);
    final totalAmount = (subtotal - clampedDiscount).clamp(0.0, subtotal);
    final totalCost = state.totalCost;
    final amountPaid = event.amountPaid > 0 ? event.amountPaid : 0.0;
    final changeGiven =
        amountPaid > totalAmount ? (amountPaid - totalAmount) : 0.0;

    // 1. Deduct sold quantities from latest stock in database (by ID so barcode-less items work too)
    for (final cartItem in soldItems) {
      if (cartItem.isQuickAmount) continue;
      final freshResult = await getProductByIdUseCase(cartItem.product.id);
      final currentProduct = freshResult.getOrElse((_) => cartItem.product);
      final newStock =
          (currentProduct.stock - cartItem.quantity).clamp(0.0, 999999.0);
      final updatedProduct = currentProduct.copyWith(stock: newStock);
      final updateResult = await updateProductUseCase(updatedProduct);
      if (updateResult.isLeft()) {
        emit(state.copyWith(
          isProcessing: false,
          isPrinting: false,
          error: 'saleFailed',
          errorVersion: state.errorVersion + 1,
        ));
        return;
      }
    }

    final isCreditSale =
        event.creditCustomerId != null && event.creditCustomerId!.isNotEmpty;
    final creditAmount = isCreditSale
        ? (totalAmount - amountPaid).clamp(0.0, totalAmount)
        : 0.0;

    // 2. Persist sale invoice in local database
    final saleRecord = Sale(
      id: const Uuid().v4(),
      createdAt: DateTime.now(),
      items: soldItems
          .map((item) => SaleItem(
                productId: item.product.id,
                productName: item.product.name,
                barcode: item.product.barcode,
                unit: item.product.unit,
                unitPrice: item.product.price,
                costPrice: item.product.costPrice,
                quantity: item.quantity,
                isQuickSale: item.isQuickAmount,
              ))
          .toList(),
      totalAmount: totalAmount,
      totalCost: totalCost,
      discountAmount: clampedDiscount,
      amountPaid: amountPaid,
      changeGiven: changeGiven,
      isCreditSale: isCreditSale,
      customerName: event.creditCustomerName ?? '',
      creditAmount: creditAmount,
    );

    final savedSaleResult = await saveSaleUseCase(saleRecord);
    int? invoiceNumber;
    savedSaleResult.fold(
      (_) {},
      (saved) => invoiceNumber = saved.invoiceNumber,
    );

    // 2b. Record customer debt if this is a credit sale
    if (isCreditSale && creditAmount > 0 && creditRepository != null) {
      await creditRepository!.recordDebt(
        customerId: event.creditCustomerId!,
        amount: creditAmount,
        note: event.creditNote ?? '',
        saleId: saleRecord.id,
        invoiceNumber: invoiceNumber,
      );
    }

    // 2c. Append immutable audit log entry for manual reconciliation
    if (auditLogRepository != null) {
      final itemsSummary = soldItems
          .map((i) =>
              '${i.formattedQuantity()} × ${i.product.name} (${i.total.toStringAsFixed(2)} DH)')
          .join(' • ');
      final parts = <String>[
        itemsSummary,
        if (clampedDiscount > 0)
          'Remise: -${clampedDiscount.toStringAsFixed(2)} DH',
        if (isCreditSale)
          'Client: ${event.creditCustomerName ?? ''} | Avance: ${amountPaid.toStringAsFixed(2)} DH | Crédit: ${creditAmount.toStringAsFixed(2)} DH'
        else if (amountPaid > 0)
          'Reçu: ${amountPaid.toStringAsFixed(2)} DH | Monnaie: ${changeGiven.toStringAsFixed(2)} DH',
      ];
      await auditLogRepository!.append(
        type: isCreditSale
            ? AuditEventType.saleCredit
            : AuditEventType.saleCash,
        title: isCreditSale
            ? '#${invoiceNumber ?? '-'} · ${event.creditCustomerName ?? ''}'
            : '#${invoiceNumber ?? '-'}',
        details: parts.join('\n'),
        amount: isCreditSale ? creditAmount : totalAmount,
        referenceId: saleRecord.id,
        invoiceNumber: invoiceNumber,
      );
    }

    // 3. If printing requested, attempt to print without blocking the sale
    bool printed = false;
    String? printError;
    if (event.withPrint) {
      final printerHelper = PrinterHelper();
      try {
        bool connected = await printerHelper.checkConnection();
        if (!connected) {
          final savedMac = HiveDatabase.settingsBox.get('printer_mac') as String?;
          if (savedMac != null && savedMac.isNotEmpty) {
            connected = await printerHelper.connect(savedMac);
          }
        }

        if (connected) {
          final itemsPayload = soldItems
              .map((item) => {
                    'name': item.product.name,
                    'qty': item.formattedQuantity(),
                    'price': item.product.price,
                    'total': item.total,
                  })
              .toList();

          final paperWidthMm = (HiveDatabase.settingsBox
              .get('printer_paper_mm', defaultValue: 58) as int);

          final labels = event.receiptLabels ??
              const ReceiptLabels(
                item: 'Article',
                price: 'Prix',
                total: 'Total',
                grandTotal: 'TOTAL',
                currency: 'DH',
                isRtl: false,
              );

          printed = await printerHelper.printReceipt(
            shopName: event.shopName ?? '',
            address1: event.address1 ?? '',
            address2: event.address2 ?? '',
            phone: event.phone ?? '',
            items: itemsPayload,
            total: totalAmount,
            discountAmount: clampedDiscount,
            footer: event.footer ?? '',
            labels: labels,
            paperWidthMm: paperWidthMm,
            invoiceNumber: invoiceNumber,
            amountPaid: amountPaid,
            changeGiven: changeGiven,
          );
          if (!printed) {
            printError = 'printFailedStockSaved';
          }
        } else {
          printError = 'printFailedStockSaved';
        }
      } catch (_) {
        printError = 'printFailedStockSaved';
      }
    }

    // 4. Mark sale as completed and clear cart
    emit(state.copyWith(
      isProcessing: false,
      isPrinting: false,
      printSuccess: printed,
      saleSuccess: true,
      error: printError,
      clearError: printError == null,
      errorVersion:
          printError != null ? state.errorVersion + 1 : state.errorVersion,
      cartItems: const [],
    ));
  }
}
