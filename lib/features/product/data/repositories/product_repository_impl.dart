import 'package:fpdart/fpdart.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    try {
      final box = HiveDatabase.productBox;
      final products = box.values.map((m) => m.toEntity()).toList();
      return Right(products);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Product>> getProductById(String id) async {
    try {
      final box = HiveDatabase.productBox;
      final model = box.get(id);
      if (model != null) {
        return Right(model.toEntity());
      }
      return const Left(NotFoundFailure('barcodeNotFound'));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Product>> getProductByBarcode(String barcode) async {
    try {
      final target = barcode.trim();
      if (target.isEmpty) {
        return const Left(NotFoundFailure('barcodeNotFound'));
      }
      final box = HiveDatabase.productBox;
      for (final item in box.values) {
        if (item.barcode.trim() == target) {
          return Right(item.toEntity());
        }
      }
      return const Left(NotFoundFailure('barcodeNotFound'));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addProduct(Product product) async {
    try {
      final box = HiveDatabase.productBox;
      final normalizedBarcode = product.barcode.trim();
      // Barcode is optional; only enforce uniqueness when non-empty
      if (normalizedBarcode.isNotEmpty) {
        final duplicate = box.values.any(
          (existing) => existing.barcode.trim() == normalizedBarcode,
        );
        if (duplicate) {
          return const Left(DuplicateFailure('barcodeAlreadyExists'));
        }
      }

      final model = ProductModel(
        id: product.id,
        name: product.name.trim(),
        barcode: normalizedBarcode,
        price: product.price,
        costPrice: product.costPrice,
        stock: product.stock,
        unit: product.unit,
        isQuickItem: product.isQuickItem,
        imageUrl: product.imageUrl.trim(),
      );
      await box.put(model.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateProduct(Product product) async {
    try {
      final box = HiveDatabase.productBox;
      final normalizedBarcode = product.barcode.trim();
      if (normalizedBarcode.isNotEmpty) {
        final duplicate = box.values.any(
          (existing) =>
              existing.id != product.id &&
              existing.barcode.trim() == normalizedBarcode,
        );
        if (duplicate) {
          return const Left(DuplicateFailure('barcodeAlreadyExists'));
        }
      }

      final model = ProductModel(
        id: product.id,
        name: product.name.trim(),
        barcode: normalizedBarcode,
        price: product.price,
        costPrice: product.costPrice,
        stock: product.stock,
        unit: product.unit,
        isQuickItem: product.isQuickItem,
        imageUrl: product.imageUrl.trim(),
      );
      await box.put(model.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    try {
      final box = HiveDatabase.productBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
