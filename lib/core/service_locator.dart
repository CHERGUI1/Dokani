import 'package:get_it/get_it.dart';
import '../features/audit_log/data/repositories/audit_log_repository.dart';
import '../features/audit_log/presentation/bloc/audit_log_cubit.dart';
import '../features/billing/presentation/bloc/billing_bloc.dart';
import '../features/credit/data/repositories/credit_repository_impl.dart';
import '../features/credit/domain/repositories/credit_repository.dart';
import '../features/credit/presentation/bloc/credit_bloc.dart';
import '../features/product/data/repositories/product_repository_impl.dart';
import '../features/product/domain/repositories/product_repository.dart';
import '../features/product/domain/usecases/product_usecases.dart';
import '../features/product/presentation/bloc/product_bloc.dart';
import '../features/sales/data/repositories/sales_repository_impl.dart';
import '../features/sales/domain/repositories/sales_repository.dart';
import '../features/sales/domain/usecases/sales_usecases.dart';
import '../features/sales/presentation/bloc/sales_bloc.dart';
import '../features/shop/data/repositories/shop_repository_impl.dart';
import '../features/shop/domain/repositories/shop_repository.dart';
import '../features/shop/domain/usecases/shop_usecases.dart';
import '../features/shop/presentation/bloc/shop_bloc.dart';
import '../features/settings/data/repositories/printer_repository_impl.dart';
import '../features/settings/domain/repositories/printer_repository.dart';
import '../features/settings/presentation/bloc/printer_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Audit Log
  sl.registerLazySingleton(() => AuditLogRepository());
  sl.registerFactory(() => AuditLogCubit(repository: sl()));

  // Blocs
  sl.registerFactory(
    () => ProductBloc(
      getProductsUseCase: sl(),
      addProductUseCase: sl(),
      updateProductUseCase: sl(),
      deleteProductUseCase: sl(),
      auditLogRepository: sl(),
    ),
  );

  sl.registerFactory(
    () => BillingBloc(
      getProductByBarcodeUseCase: sl(),
      getProductByIdUseCase: sl(),
      updateProductUseCase: sl(),
      saveSaleUseCase: sl(),
      creditRepository: sl(),
      auditLogRepository: sl(),
    ),
  );

  sl.registerFactory(
    () => SalesBloc(
      getSalesUseCase: sl(),
      cancelSaleUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => CreditBloc(
      repository: sl(),
    ),
  );

  sl.registerFactory(
    () => ShopBloc(
      getShopUseCase: sl(),
      updateShopUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => PrinterBloc(
      repository: sl(),
    ),
  );

  // Features - Product
  sl.registerLazySingleton(() => GetProductsUseCase(sl()));
  sl.registerLazySingleton(() => GetProductByIdUseCase(sl()));
  sl.registerLazySingleton(() => AddProductUseCase(sl()));
  sl.registerLazySingleton(() => UpdateProductUseCase(sl()));
  sl.registerLazySingleton(() => DeleteProductUseCase(sl()));
  sl.registerLazySingleton(() => GetProductByBarcodeUseCase(sl()));

  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(),
  );

  // Features - Sales
  sl.registerLazySingleton(() => GetSalesUseCase(sl()));
  sl.registerLazySingleton(() => SaveSaleUseCase(sl()));
  sl.registerLazySingleton(() => CancelSaleUseCase(sl()));

  sl.registerLazySingleton<SalesRepository>(
    () => SalesRepositoryImpl(auditLogRepository: sl()),
  );

  // Features - Credit Book
  sl.registerLazySingleton<CreditRepository>(
    () => CreditRepositoryImpl(auditLogRepository: sl()),
  );

  // Features - Shop
  sl.registerLazySingleton(() => GetShopUseCase(sl()));
  sl.registerLazySingleton(() => UpdateShopUseCase(sl()));

  sl.registerLazySingleton<ShopRepository>(
    () => ShopRepositoryImpl(),
  );

  // Features - Settings / Printer
  sl.registerLazySingleton<PrinterRepository>(
    () => PrinterRepositoryImpl(),
  );
}
