import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/credit_customer.dart';

abstract class CreditRepository {
  Future<Either<Failure, List<CreditCustomer>>> getCustomers();
  Future<Either<Failure, List<CreditTransaction>>> getAllTransactions();
  Future<Either<Failure, CreditCustomer>> addCustomer({
    required String name,
    String phone = '',
  });
  Future<Either<Failure, void>> updateCustomer(CreditCustomer customer);
  Future<Either<Failure, void>> deleteCustomer(String customerId);
  Future<Either<Failure, void>> recordDebt({
    required String customerId,
    required double amount,
    String note = '',
    String? saleId,
    int? invoiceNumber,
  });
  Future<Either<Failure, void>> recordPayment({
    required String customerId,
    required double amount,
    String note = '',
  });
}
