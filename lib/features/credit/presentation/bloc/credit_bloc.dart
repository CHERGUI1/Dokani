import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/credit_repository.dart';
import 'credit_event.dart';
import 'credit_state.dart';

class CreditBloc extends Bloc<CreditEvent, CreditState> {
  final CreditRepository repository;

  CreditBloc({required this.repository}) : super(const CreditState()) {
    on<LoadCreditsEvent>(_onLoad);
    on<AddCreditCustomerEvent>(_onAddCustomer);
    on<UpdateCreditCustomerEvent>(_onUpdateCustomer);
    on<DeleteCreditCustomerEvent>(_onDeleteCustomer);
    on<RecordDebtEvent>(_onRecordDebt);
    on<RecordPaymentEvent>(_onRecordPayment);
  }

  Future<void> _onLoad(
      LoadCreditsEvent event, Emitter<CreditState> emit) async {
    emit(state.copyWith(status: CreditStatus.loading, clearMessage: true));
    final customersRes = await repository.getCustomers();
    final txRes = await repository.getAllTransactions();

    customersRes.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (customers) {
        final txs = txRes.getOrElse((_) => const []);
        emit(state.copyWith(
          status: CreditStatus.loaded,
          customers: customers,
          transactions: txs,
          clearMessage: true,
        ));
      },
    );
  }

  Future<void> _onAddCustomer(
      AddCreditCustomerEvent event, Emitter<CreditState> emit) async {
    final res = await repository.addCustomer(
      name: event.name,
      phone: event.phone,
    );
    res.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (_) {
        emit(state.copyWith(
          status: CreditStatus.success,
          messageKey: 'customerAddedSuccess',
          messageVersion: state.messageVersion + 1,
        ));
        add(LoadCreditsEvent());
      },
    );
  }

  Future<void> _onUpdateCustomer(
      UpdateCreditCustomerEvent event, Emitter<CreditState> emit) async {
    final res = await repository.updateCustomer(event.customer);
    res.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (_) {
        emit(state.copyWith(
          status: CreditStatus.success,
          messageKey: 'customerUpdatedSuccess',
          messageVersion: state.messageVersion + 1,
        ));
        add(LoadCreditsEvent());
      },
    );
  }

  Future<void> _onDeleteCustomer(
      DeleteCreditCustomerEvent event, Emitter<CreditState> emit) async {
    final res = await repository.deleteCustomer(event.customerId);
    res.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (_) {
        emit(state.copyWith(
          status: CreditStatus.success,
          messageKey: 'customerDeletedSuccess',
          messageVersion: state.messageVersion + 1,
        ));
        add(LoadCreditsEvent());
      },
    );
  }

  Future<void> _onRecordDebt(
      RecordDebtEvent event, Emitter<CreditState> emit) async {
    final res = await repository.recordDebt(
      customerId: event.customerId,
      amount: event.amount,
      note: event.note,
      saleId: event.saleId,
      invoiceNumber: event.invoiceNumber,
    );
    res.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (_) {
        emit(state.copyWith(
          status: CreditStatus.success,
          messageKey: 'debtRecordedSuccess',
          messageVersion: state.messageVersion + 1,
        ));
        add(LoadCreditsEvent());
      },
    );
  }

  Future<void> _onRecordPayment(
      RecordPaymentEvent event, Emitter<CreditState> emit) async {
    final res = await repository.recordPayment(
      customerId: event.customerId,
      amount: event.amount,
      note: event.note,
    );
    res.fold(
      (failure) => emit(state.copyWith(
        status: CreditStatus.error,
        messageKey: failure.message,
        messageVersion: state.messageVersion + 1,
      )),
      (_) {
        emit(state.copyWith(
          status: CreditStatus.success,
          messageKey: 'paymentRecordedSuccess',
          messageVersion: state.messageVersion + 1,
        ));
        add(LoadCreditsEvent());
      },
    );
  }
}
