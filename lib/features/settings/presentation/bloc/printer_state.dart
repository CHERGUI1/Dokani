import 'package:equatable/equatable.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

enum PrinterStatus {
  initial,
  scanning,
  scanSuccess,
  scanFailure,
  connecting,
  connected,
  connectionFailure,
  disconnected,
  testPrinting,
  testPrintSuccess,
  testPrintFailure,
}

class PrinterState extends Equatable {
  final PrinterStatus status;
  final String? connectedMac;
  final String? connectedName;
  final bool isLiveConnected;
  final int paperWidthMm;
  final List<BluetoothInfo> devices;
  final String? errorKey;

  const PrinterState({
    this.status = PrinterStatus.initial,
    this.connectedMac,
    this.connectedName,
    this.isLiveConnected = false,
    this.paperWidthMm = 58,
    this.devices = const [],
    this.errorKey,
  });

  PrinterState copyWith({
    PrinterStatus? status,
    String? connectedMac,
    String? connectedName,
    bool clearPrinter = false,
    bool? isLiveConnected,
    int? paperWidthMm,
    List<BluetoothInfo>? devices,
    String? errorKey,
    bool clearError = false,
  }) {
    return PrinterState(
      status: status ?? this.status,
      connectedMac: clearPrinter ? null : (connectedMac ?? this.connectedMac),
      connectedName: clearPrinter ? null : (connectedName ?? this.connectedName),
      isLiveConnected: isLiveConnected ?? this.isLiveConnected,
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      devices: devices ?? this.devices,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [
        status,
        connectedMac,
        connectedName,
        isLiveConnected,
        paperWidthMm,
        devices,
        errorKey,
      ];
}
