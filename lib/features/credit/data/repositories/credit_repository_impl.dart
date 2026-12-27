import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../../audit_log/data/repositories/audit_log_repository.dart';
import '../../../audit_log/domain/entities/audit_log_entry.dart';
import '../../domain/entities/credit_customer.dart';
import '../../domain/repositories/credit_repository.dart';
import '../models/credit_model.dart';

class CreditRepositoryImpl implements CreditRepository {
  final AuditLogRepository? auditLogRepository;

  CreditRepositoryImpl({this.auditLogRepository});
  @override
  Future<Either<Failure, List<CreditCustomer>>> getCustomers() async {
    try {
      final box = HiveDatabase.creditCustomersBox;
      final customers = box.values.map((m) => m.toEntity()).toList()
        ..sort((a, b) {
          final byBalance = b.balance.compareTo(a.balance);
          if (byBalance != 0) return byBalance;
          return b.updatedAt.compareTo(a.updatedAt);
        });
      return Right(customers);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CreditTransaction>>> getAllTransactions() async {
    try {
      final box = HiveDatabase.creditTransactionsBox;
      final txs = box.values.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Right(txs);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CreditCustomer>> addCustomer({
    required String name,
    String phone = '',
  }) async {
    try {
      final now = DateTime.now();
      final customer = CreditCustomer(
        id: const Uuid().v4(),
        name: name.trim(),
        phone: phone.trim(),
        balance: 0.0,
        createdAt: now,
        updatedAt: now,
      );
      await HiveDatabase.creditCustomersBox
          .put(customer.id, CreditCustomerModel.fromEntity(customer));
      return Right(customer);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateCustomer(CreditCustomer customer) async {
    try {
      final updated = customer.copyWith(
        name: customer.name.trim(),
        phone: customer.phone.trim(),
        updatedAt: DateTime.now(),
      );
      await HiveDatabase.creditCustomersBox
          .put(updated.id, CreditCustomerModel.fromEntity(updated));
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCustomer(String customerId) async {
    try {
      await HiveDatabase.creditCustomersBox.delete(customerId);
      final txBox = HiveDatabase.creditTransactionsBox;
      final keysToDelete = txBox.values
          .where((tx) => tx.customerId == customerId)
          .map((tx) => tx.id)
          .toList();
      for (final key in keysToDelete) {
        await txBox.delete(key);
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> recordDebt({
    required String customerId,
    required double amount,
    String note = '',
    String? saleId,
    int? invoiceNumber,
  }) async {
    try {
      if (amount <= 0) return const Right(null);
      final customerBox = HiveDatabase.creditCustomersBox;
      final existing = customerBox.get(customerId);
      if (existing == null) {
        return const Left(NotFoundFailure('customerNotFound'));
      }

      final now = DateTime.now();
      final tx = CreditTransaction(
        id: const Uuid().v4(),
        customerId: customerId,
        type: CreditTransactionType.debt,
        amount: amount,
        note: note.trim(),
        saleId: saleId,
        invoiceNumber: invoiceNumber,
        createdAt: now,
      );
      await HiveDatabase.creditTransactionsBox
          .put(tx.id, CreditTransactionModel.fromEntity(tx));

      final oldBalance = existing.balance;
      final newBalance = oldBalance + amount;
      final updatedCustomer = existing.toEntity().copyWith(
            balance: newBalance,
            updatedAt: now,
          );
      await customerBox.put(
        updatedCustomer.id,
        CreditCustomerModel.fromEntity(updatedCustomer),
      );

      // Log standalone manual debts (checkout credit sales are logged by BillingBloc)
      if (saleId == null && auditLogRepository != null) {
        await auditLogRepository!.append(
          type: AuditEventType.creditDebtManual,
          title: existing.name,
          details:
              '${oldBalance.toStringAsFixed(2)} DH → ${newBalance.toStringAsFixed(2)} DH${note.trim().isNotEmpty ? '\n${note.trim()}' : ''}',
          amount: amount,
          referenceId: existing.id,
        );
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> recordPayment({
    required String customerId,
    required double amount,
    String note = '',
  }) async {
    try {
      if (amount <= 0) return const Right(null);
      final customerBox = HiveDatabase.creditCustomersBox;
      final existing = customerBox.get(customerId);
      if (existing == null) {
        return const Left(NotFoundFailure('customerNotFound'));
      }

      final now = DateTime.now();
      final tx = CreditTransaction(
        id: const Uuid().v4(),
        customerId: customerId,
        type: CreditTransactionType.payment,
        amount: amount,
        note: note.trim(),
        createdAt: now,
      );
      await HiveDatabase.creditTransactionsBox
          .put(tx.id, CreditTransactionModel.fromEntity(tx));

      final oldBalance = existing.balance;
      final newBalance = (oldBalance - amount).clamp(0.0, 9999999.0);
      final updatedCustomer = existing.toEntity().copyWith(
            balance: newBalance,
            updatedAt: now,
          );
      await customerBox.put(
        updatedCustomer.id,
        CreditCustomerModel.fromEntity(updatedCustomer),
      );

      if (auditLogRepository != null) {
        await auditLogRepository!.append(
          type: AuditEventType.creditPayment,
          title: existing.name,
          details:
              '${oldBalance.toStringAsFixed(2)} DH → ${newBalance.toStringAsFixed(2)} DH${note.trim().isNotEmpty ? '\n${note.trim()}' : ''}',
          amount: amount,
          referenceId: existing.id,
        );
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
