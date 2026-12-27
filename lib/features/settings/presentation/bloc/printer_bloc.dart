import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/printer_repository.dart';
import 'printer_event.dart';
import 'printer_state.dart';

class PrinterBloc extends Bloc<PrinterEvent, PrinterState> {
  final PrinterRepository repository;

  PrinterBloc({required this.repository}) : super(const PrinterState()) {
    on<InitPrinterEvent>(_onInit);
    on<ScanPrintersEvent>(_onScan);
    on<ConnectPrinterEvent>(_onConnect);
    on<DisconnectPrinterEvent>(_onDisconnect);
    on<ChangePaperWidthEvent>(_onChangePaperWidth);
    on<TestPrintEvent>(_onTestPrint);
  }

  Future<void> _onInit(
      InitPrinterEvent event, Emitter<PrinterState> emit) async {
    final mac = repository.getSavedPrinterMac();
    final name = repository.getSavedPrinterName();
    final paperWidth = repository.getPaperWidthMm();
    final isLive = await repository.checkConnectionStatus();

    emit(state.copyWith(
      status: PrinterStatus.initial,
      connectedMac: mac,
      connectedName: name,
      isLiveConnected: isLive && mac != null,
      paperWidthMm: paperWidth,
      clearError: true,
    ));
  }

  Future<void> _onScan(
      ScanPrintersEvent event, Emitter<PrinterState> emit) async {
    emit(state.copyWith(status: PrinterStatus.scanning, clearError: true));
    try {
      final devices = await repository.scanDevices();
      if (devices.isEmpty) {
        emit(state.copyWith(
          status: PrinterStatus.scanSuccess,
          devices: const [],
          errorKey: 'noPairedDevices',
        ));
        return;
      }
      emit(state.copyWith(
        status: PrinterStatus.scanSuccess,
        devices: devices,
        clearError: true,
      ));
    } catch (e) {
      final isPermError = e.toString().contains('bluetoothPermissionDenied');
      emit(state.copyWith(
        status: PrinterStatus.scanFailure,
        errorKey: isPermError ? 'bluetoothPermissionDenied' : 'error',
      ));
    }
  }

  Future<void> _onConnect(
      ConnectPrinterEvent event, Emitter<PrinterState> emit) async {
    emit(state.copyWith(status: PrinterStatus.connecting, clearError: true));
    final success = await repository.connect(event.mac);
    if (success) {
      await repository.savePrinterData(event.mac, event.name);
      emit(state.copyWith(
        status: PrinterStatus.connected,
        connectedMac: event.mac,
        connectedName: event.name,
        isLiveConnected: true,
        clearError: true,
      ));
    } else {
      emit(state.copyWith(
        status: PrinterStatus.connectionFailure,
        isLiveConnected: false,
        errorKey: 'printerConnectionFailed',
      ));
    }
  }

  Future<void> _onDisconnect(
      DisconnectPrinterEvent event, Emitter<PrinterState> emit) async {
    await repository.disconnect();
    await repository.clearPrinterData();
    emit(state.copyWith(
      status: PrinterStatus.disconnected,
      clearPrinter: true,
      isLiveConnected: false,
      clearError: true,
    ));
  }

  Future<void> _onChangePaperWidth(
      ChangePaperWidthEvent event, Emitter<PrinterState> emit) async {
    final validWidth = event.widthMm == 80 ? 80 : 58;
    await repository.savePaperWidthMm(validWidth);
    emit(state.copyWith(paperWidthMm: validWidth));
  }

  Future<void> _onTestPrint(
      TestPrintEvent event, Emitter<PrinterState> emit) async {
    emit(state.copyWith(status: PrinterStatus.testPrinting, clearError: true));

    bool connected = await repository.checkConnectionStatus();
    if (!connected && state.connectedMac != null) {
      connected = await repository.connect(state.connectedMac!);
    }

    if (!connected) {
      emit(state.copyWith(
        status: PrinterStatus.testPrintFailure,
        isLiveConnected: false,
        errorKey: 'testPrintFailed',
      ));
      return;
    }

    final ok = await repository.testPrint(
      shopName: event.shopName,
      title: event.title,
      message: event.message,
      isRtl: event.isRtl,
    );

    emit(state.copyWith(
      status: ok
          ? PrinterStatus.testPrintSuccess
          : PrinterStatus.testPrintFailure,
      isLiveConnected: ok,
      errorKey: ok ? null : 'testPrintFailed',
      clearError: ok,
    ));
  }
}
