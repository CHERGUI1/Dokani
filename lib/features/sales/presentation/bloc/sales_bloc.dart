import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/sales_usecases.dart';
import 'sales_event.dart';
import 'sales_state.dart';

class SalesBloc extends Bloc<SalesEvent, SalesState> {
  final GetSalesUseCase getSalesUseCase;
  final CancelSaleUseCase cancelSaleUseCase;

  SalesBloc({
    required this.getSalesUseCase,
    required this.cancelSaleUseCase,
  }) : super(const SalesState()) {
    on<LoadSalesEvent>(_onLoadSales);
    on<ChangeSalesPeriodEvent>(_onChangePeriod);
    on<CancelSaleEvent>(_onCancelSale);
  }

  Future<void> _onLoadSales(
      LoadSalesEvent event, Emitter<SalesState> emit) async {
    emit(state.copyWith(status: SalesStatus.loading, clearMessage: true));
    final result = await getSalesUseCase(NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: SalesStatus.error,
        messageKey: failure.message,
      )),
      (sales) => emit(state.copyWith(
        status: SalesStatus.loaded,
        allSales: sales,
        clearMessage: true,
      )),
    );
  }

  void _onChangePeriod(
      ChangeSalesPeriodEvent event, Emitter<SalesState> emit) {
    emit(state.copyWith(
      selectedPeriod: event.period,
      clearMessage: true,
    ));
  }

  Future<void> _onCancelSale(
      CancelSaleEvent event, Emitter<SalesState> emit) async {
    emit(state.copyWith(status: SalesStatus.loading, clearMessage: true));
    final result = await cancelSaleUseCase(event.saleId);
    result.fold(
      (failure) => emit(state.copyWith(
        status: SalesStatus.error,
        messageKey: failure.message,
      )),
      (_) {
        emit(state.copyWith(
          status: SalesStatus.success,
          messageKey: 'saleCancelledSuccess',
        ));
        add(LoadSalesEvent());
      },
    );
  }
}
