import 'package:hive_flutter/hive_flutter.dart';
import '../../features/audit_log/data/models/audit_log_model.dart';
import '../../features/credit/data/models/credit_model.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/sales/data/models/sale_model.dart';
import '../../features/shop/data/models/shop_model.dart';

class HiveDatabase {
  static const String productBoxName = 'products';
  static const String shopBoxName = 'shop';
  static const String settingsBoxName = 'settings';
  static const String salesBoxName = 'sales';
  static const String creditCustomersBoxName = 'credit_customers';
  static const String creditTransactionsBoxName = 'credit_transactions';
  static const String auditLogsBoxName = 'audit_logs';

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register Adapters
    Hive.registerAdapter(ProductModelAdapter());
    Hive.registerAdapter(ShopModelAdapter());
    Hive.registerAdapter(SaleItemModelAdapter());
    Hive.registerAdapter(SaleModelAdapter());
    Hive.registerAdapter(CreditTransactionModelAdapter());
    Hive.registerAdapter(CreditCustomerModelAdapter());
    Hive.registerAdapter(AuditLogModelAdapter());

    // Open Boxes
    await Hive.openBox<ProductModel>(productBoxName);
    await Hive.openBox<ShopModel>(shopBoxName);
    await Hive.openBox(settingsBoxName);
    await Hive.openBox<SaleModel>(salesBoxName);
    await Hive.openBox<CreditCustomerModel>(creditCustomersBoxName);
    await Hive.openBox<CreditTransactionModel>(creditTransactionsBoxName);
    await Hive.openBox<AuditLogModel>(auditLogsBoxName);
  }

  static Box<ProductModel> get productBox =>
      Hive.box<ProductModel>(productBoxName);
  static Box<ShopModel> get shopBox => Hive.box<ShopModel>(shopBoxName);
  static Box get settingsBox => Hive.box(settingsBoxName);
  static Box<SaleModel> get salesBox => Hive.box<SaleModel>(salesBoxName);
  static Box<CreditCustomerModel> get creditCustomersBox =>
      Hive.box<CreditCustomerModel>(creditCustomersBoxName);
  static Box<CreditTransactionModel> get creditTransactionsBox =>
      Hive.box<CreditTransactionModel>(creditTransactionsBoxName);
  static Box<AuditLogModel> get auditLogsBox =>
      Hive.box<AuditLogModel>(auditLogsBoxName);
}
