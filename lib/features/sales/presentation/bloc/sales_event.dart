import 'package:equatable/equatable.dart';
import 'sales_state.dart';

abstract class SalesEvent extends Equatable {
  const SalesEvent();

  @override
  List<Object?> get props => [];
}

class LoadSalesEvent extends SalesEvent {}

class ChangeSalesPeriodEvent extends SalesEvent {
  final SalesPeriod period;
  const ChangeSalesPeriodEvent(this.period);

  @override
  List<Object?> get props => [period];
}

class CancelSaleEvent extends SalesEvent {
  final String saleId;
  const CancelSaleEvent(this.saleId);

  @override
  List<Object?> get props => [saleId];
}
