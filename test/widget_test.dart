import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import 'package:billing_app/core/error/failure.dart';
import 'package:billing_app/core/localization/app_localizations.dart';
import 'package:billing_app/core/utils/app_validators.dart';
import 'package:billing_app/features/billing/domain/entities/cart_item.dart';
import 'package:billing_app/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';
import 'package:billing_app/features/product/domain/repositories/product_repository.dart';
import 'package:billing_app/features/product/domain/usecases/product_usecases.dart';
import 'package:billing_app/features/sales/domain/entities/sale.dart';
import 'package:billing_app/features/sales/domain/repositories/sales_repository.dart';
import 'package:billing_app/features/sales/domain/usecases/sales_usecases.dart';
import 'package:billing_app/features/sales/presentation/bloc/sales_state.dart';

class _FakeProductRepository implements ProductRepository {
  final Map<String, Product> _store = {};

  _FakeProductRepository(List<Product> seed) {
    for (final p in seed) {
      _store[p.id] = p;
    }
  }

  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    return Right(_store.values.toList());
  }

  @override
  Future<Either<Failure, Product>> getProductById(String id) async {
    final p = _store[id];
    if (p != null) return Right(p);
    return const Left(NotFoundFailure('barcodeNotFound'));
  }

  @override
  Future<Either<Failure, Product>> getProductByBarcode(String barcode) async {
    final target = barcode.trim();
    if (target.isEmpty) {
      return const Left(NotFoundFailure('barcodeNotFound'));
    }
    for (final p in _store.values) {
      if (p.barcode.trim() == target) {
        return Right(p);
      }
    }
    return const Left(NotFoundFailure('barcodeNotFound'));
  }

  @override
  Future<Either<Failure, void>> addProduct(Product product) async {
    _store[product.id] = product;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> updateProduct(Product product) async {
    _store[product.id] = product;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    _store.remove(id);
    return const Right(null);
  }
}

class _FakeSalesRepository implements SalesRepository {
  final List<Sale> sales = [];
  int _counter = 0;

  @override
  Future<Either<Failure, List<Sale>>> getSales() async => Right(sales);

  @override
  Future<Either<Failure, Sale>> saveSale(Sale sale) async {
    _counter++;
    final numbered = sale.copyWith(invoiceNumber: _counter);
    sales.add(numbered);
    return Right(numbered);
  }

  @override
  Future<Either<Failure, void>> cancelSale(String saleId) async {
    final idx = sales.indexWhere((s) => s.id == saleId);
    if (idx >= 0) {
      sales[idx] = sales[idx].copyWith(isCancelled: true);
    }
    return const Right(null);
  }
}

void main() {
  group('AppValidators', () {
    test('parsePrice supports both dot and comma decimals', () {
      expect(AppValidators.parsePrice('12.50'), 12.5);
      expect(AppValidators.parsePrice('12,50'), 12.5);
      expect(AppValidators.parsePrice(' 7,25 '), 7.25);
      expect(AppValidators.parsePrice('abc'), isNull);
    });

    test('stock validator supports integer and decimal kg modes', () {
      final pieceValidator = AppValidators.stock(
        requiredMessage: 'req',
        invalidMessage: 'inv',
        allowDecimal: false,
      );
      expect(pieceValidator('3.5'), 'inv');
      expect(pieceValidator('10'), isNull);

      final kgValidator = AppValidators.stock(
        requiredMessage: 'req',
        invalidMessage: 'inv',
        allowDecimal: true,
      );
      expect(kgValidator('12,5'), isNull);
      expect(kgValidator('-1'), 'inv');
    });
  });

  group('Weighted Products, Quick Sales & Sales Persistence', () {
    test('sells 0.5 kg flour without barcode, deducts stock, and records profit',
        () async {
      const flour = Product(
        id: 'flour-1',
        name: 'طحين ممتاز',
        barcode: '',
        price: 10.0,
        costPrice: 7.0,
        stock: 20.0,
        unit: ProductUnit.kg,
        isQuickItem: true,
      );
      final productRepo = _FakeProductRepository([flour]);
      final salesRepo = _FakeSalesRepository();
      final bloc = BillingBloc(
        getProductByBarcodeUseCase: GetProductByBarcodeUseCase(productRepo),
        getProductByIdUseCase: GetProductByIdUseCase(productRepo),
        updateProductUseCase: UpdateProductUseCase(productRepo),
        saveSaleUseCase: SaveSaleUseCase(salesRepo),
      );

      // Add 0.5 kg flour (5 DH) + 3 DH quick amount sale
      bloc.add(const AddProductToCartEvent(flour, quantity: 0.5));
      bloc.add(const AddQuickAmountSaleEvent(label: 'خبز', amount: 3.0));
      await Future.delayed(const Duration(milliseconds: 40));

      expect(bloc.state.cartItems.length, 2);
      expect(bloc.state.totalAmount, 8.0);

      // Customer pays 20 DH -> 12 DH change
      bloc.add(const ConfirmSaleEvent(withPrint: false, amountPaid: 20.0));
      await Future.delayed(const Duration(milliseconds: 60));

      expect(bloc.state.saleSuccess, isTrue);
      expect(bloc.state.cartItems, isEmpty);

      // Check fractional stock deduction (20.0 - 0.5 = 19.5 kg)
      final refreshed = await productRepo.getProductById('flour-1');
      expect(refreshed.getOrElse((_) => flour).stock, 19.5);

      // Check persisted invoice & profit
      expect(salesRepo.sales.length, 1);
      final saved = salesRepo.sales.first;
      expect(saved.invoiceNumber, 1);
      expect(saved.totalAmount, 8.0);
      expect(saved.totalCost, 3.5); // 0.5 * 7.0 + 0
      expect(saved.netProfit, 4.5);
      expect(saved.amountPaid, 20.0);
      expect(saved.changeGiven, 12.0);

      await bloc.close();
    });
  });

  group('SalesState analytics', () {
    test('excludes cancelled sales from revenue and profit totals', () {
      final now = DateTime.now();
      final state = SalesState(
        selectedPeriod: SalesPeriod.today,
        allSales: [
          Sale(
            id: 's1',
            invoiceNumber: 1,
            createdAt: now,
            items: const [
              SaleItem(
                productId: 'p1',
                productName: 'حليب',
                barcode: '111',
                unitPrice: 10.0,
                costPrice: 8.0,
                quantity: 2,
              ),
            ],
            totalAmount: 20.0,
            totalCost: 16.0,
          ),
          Sale(
            id: 's2',
            invoiceNumber: 2,
            createdAt: now,
            items: const [],
            totalAmount: 50.0,
            totalCost: 30.0,
            isCancelled: true,
          ),
        ],
      );

      expect(state.activeInvoiceCount, 1);
      expect(state.totalRevenue, 20.0);
      expect(state.totalProfit, 4.0);
      expect(state.topProducts.first.name, 'حليب');
    });
  });

  group('CartItem & AppLocalizations', () {
    test('formats weighted and piece quantities properly', () {
      const flour = Product(
        id: 'f',
        name: 'Farine',
        barcode: '',
        price: 10,
        unit: ProductUnit.kg,
      );
      const item = CartItem(product: flour, quantity: 0.5);
      expect(item.formattedQuantity(), '0.5 kg');
      expect(item.total, 5.0);

      final ar = AppLocalizations(const Locale('ar'));
      expect(ar.translate('salesReports'), 'المبيعات والأرباح');
    });
  });
}
