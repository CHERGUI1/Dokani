import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/utils/local_image_cache.dart';
import '../../../audit_log/data/repositories/audit_log_repository.dart';
import '../../../audit_log/domain/entities/audit_log_entry.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/product_usecases.dart';
import '../../../../core/usecase/usecase.dart';

part 'product_event.dart';
part 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final GetProductsUseCase getProductsUseCase;
  final AddProductUseCase addProductUseCase;
  final UpdateProductUseCase updateProductUseCase;
  final DeleteProductUseCase deleteProductUseCase;
  final AuditLogRepository? auditLogRepository;

  ProductBloc({
    required this.getProductsUseCase,
    required this.addProductUseCase,
    required this.updateProductUseCase,
    required this.deleteProductUseCase,
    this.auditLogRepository,
  }) : super(const ProductState()) {
    on<LoadProducts>(_onLoadProducts);
    on<AddProduct>(_onAddProduct);
    on<UpdateProduct>(_onUpdateProduct);
    on<DeleteProduct>(_onDeleteProduct);
  }

  Future<void> _onLoadProducts(
      LoadProducts event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await getProductsUseCase(NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (products) => emit(
          state.copyWith(status: ProductStatus.loaded, products: products)),
    );
  }

  Future<void> _onAddProduct(
      AddProduct event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await addProductUseCase(event.product);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        if (event.product.imageUrl.trim().isNotEmpty) {
          LocalImageCache.cacheFromUrl(
            productId: event.product.id,
            imageUrl: event.product.imageUrl,
          );
        }
        auditLogRepository?.append(
          type: AuditEventType.productAdded,
          title: event.product.name,
          details:
              '${event.product.price.toStringAsFixed(2)} DH · Stock: ${event.product.formatQuantity(event.product.stock)}${event.product.isWeighted ? ' kg' : ''}',
          amount: event.product.price,
          referenceId: event.product.id,
        );
        emit(state.copyWith(
            status: ProductStatus.success, message: 'productAdded'));
        add(LoadProducts());
      },
    );
  }

  Future<void> _onUpdateProduct(
      UpdateProduct event, Emitter<ProductState> emit) async {
    final previous =
        state.products.where((p) => p.id == event.product.id).firstOrNull;
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await updateProductUseCase(event.product);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        if (event.product.imageUrl.trim().isNotEmpty) {
          if (previous?.imageUrl != event.product.imageUrl) {
            LocalImageCache.cacheFromUrl(
              productId: event.product.id,
              imageUrl: event.product.imageUrl,
            );
          }
        } else {
          LocalImageCache.deleteCachedImage(event.product.id);
        }
        final detailParts = <String>[];
        if (previous != null) {
          if (previous.price != event.product.price) {
            detailParts.add(
                'Prix: ${previous.price.toStringAsFixed(2)} → ${event.product.price.toStringAsFixed(2)} DH');
          }
          if (previous.stock != event.product.stock) {
            detailParts.add(
                'Stock: ${previous.formatQuantity(previous.stock)} → ${event.product.formatQuantity(event.product.stock)}');
          }
        }
        if (detailParts.isEmpty) {
          detailParts.add(
              '${event.product.price.toStringAsFixed(2)} DH · Stock: ${event.product.formatQuantity(event.product.stock)}');
        }
        auditLogRepository?.append(
          type: AuditEventType.productUpdated,
          title: event.product.name,
          details: detailParts.join(' | '),
          amount: event.product.price,
          referenceId: event.product.id,
        );
        emit(state.copyWith(
            status: ProductStatus.success, message: 'productUpdated'));
        add(LoadProducts());
      },
    );
  }

  Future<void> _onDeleteProduct(
      DeleteProduct event, Emitter<ProductState> emit) async {
    final target = state.products.where((p) => p.id == event.id).firstOrNull;
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await deleteProductUseCase(event.id);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        LocalImageCache.deleteCachedImage(event.id);
        auditLogRepository?.append(
          type: AuditEventType.productDeleted,
          title: target?.name ?? event.id,
          details: target != null
              ? '${target.price.toStringAsFixed(2)} DH · Stock: ${target.formatQuantity(target.stock)}'
              : '',
          referenceId: event.id,
        );
        emit(state.copyWith(
            status: ProductStatus.success, message: 'productDeleted'));
        add(LoadProducts());
      },
    );
  }
}
