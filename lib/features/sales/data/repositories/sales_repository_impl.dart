import 'package:fpdart/fpdart.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../../audit_log/data/repositories/audit_log_repository.dart';
import '../../../audit_log/domain/entities/audit_log_entry.dart';
import '../../../product/data/models/product_model.dart';
import '../../domain/entities/sale.dart';
import '../../domain/repositories/sales_repository.dart';
import '../models/sale_model.dart';

class SalesRepositoryImpl implements SalesRepository {
  static const String _invoiceCounterKey = 'last_invoice_number';
  final AuditLogRepository? auditLogRepository;

  SalesRepositoryImpl({this.auditLogRepository});

  @override
  Future<Either<Failure, List<Sale>>> getSales() async {
    try {
      final box = HiveDatabase.salesBox;
      final sales = box.values.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Right(sales);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Sale>> saveSale(Sale sale) async {
    try {
      final settingsBox = HiveDatabase.settingsBox;
      final lastNum =
          (settingsBox.get(_invoiceCounterKey, defaultValue: 0) as int);
      final nextNum = lastNum + 1;

      final numberedSale = sale.copyWith(invoiceNumber: nextNum);
      final model = SaleModel.fromEntity(numberedSale);

      await HiveDatabase.salesBox.put(model.id, model);
      await settingsBox.put(_invoiceCounterKey, nextNum);

      return Right(numberedSale);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> cancelSale(String saleId) async {
    try {
      final salesBox = HiveDatabase.salesBox;
      final existing = salesBox.get(saleId);
      if (existing == null) {
        return const Left(NotFoundFailure('saleNotFound'));
      }
      if (existing.isCancelled) {
        return const Right(null);
      }

      // Restore deducted stock for inventory products
      final productBox = HiveDatabase.productBox;
      for (final item in existing.items) {
        if (item.isQuickSale) continue;
        final product = productBox.get(item.productId);
        if (product != null) {
          final restored = ProductModel(
            id: product.id,
            name: product.name,
            barcode: product.barcode,
            price: product.price,
            costPrice: product.costPrice,
            stock: product.stock + item.quantity,
            unit: product.unit,
            isQuickItem: product.isQuickItem,
            imageUrl: product.imageUrl,
          );
          await productBox.put(restored.id, restored);
        }
      }

      final cancelled = SaleModel(
        id: existing.id,
        invoiceNumber: existing.invoiceNumber,
        createdAtMillis: existing.createdAtMillis,
        items: existing.items,
        totalAmount: existing.totalAmount,
        totalCost: existing.totalCost,
        discountAmount: existing.discountAmount,
        amountPaid: existing.amountPaid,
        changeGiven: existing.changeGiven,
        isCancelled: true,
        isCreditSale: existing.isCreditSale,
        customerName: existing.customerName,
        creditAmount: existing.creditAmount,
      );
      await salesBox.put(cancelled.id, cancelled);

      if (auditLogRepository != null) {
        final itemsStr = existing.items
            .map((i) => '${i.formattedQuantity()} × ${i.productName}')
            .join(' • ');
        await auditLogRepository!.append(
          type: AuditEventType.saleCancelled,
          title: '#${existing.invoiceNumber}',
          details:
              '${existing.totalAmount.toStringAsFixed(2)} DH\n$itemsStr',
          amount: existing.totalAmount,
          referenceId: existing.id,
          invoiceNumber: existing.invoiceNumber,
        );
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
