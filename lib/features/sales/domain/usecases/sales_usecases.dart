import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/sale.dart';
import '../repositories/sales_repository.dart';

class GetSalesUseCase implements UseCase<List<Sale>, NoParams> {
  final SalesRepository repository;

  GetSalesUseCase(this.repository);

  @override
  Future<Either<Failure, List<Sale>>> call(NoParams params) {
    return repository.getSales();
  }
}

class SaveSaleUseCase implements UseCase<Sale, Sale> {
  final SalesRepository repository;

  SaveSaleUseCase(this.repository);

  @override
  Future<Either<Failure, Sale>> call(Sale params) {
    return repository.saveSale(params);
  }
}

class CancelSaleUseCase implements UseCase<void, String> {
  final SalesRepository repository;

  CancelSaleUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.cancelSale(params);
  }
}
