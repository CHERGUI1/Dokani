import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/sale.dart';

abstract class SalesRepository {
  Future<Either<Failure, List<Sale>>> getSales();
  Future<Either<Failure, Sale>> saveSale(Sale sale);
  Future<Either<Failure, void>> cancelSale(String saleId);
}
