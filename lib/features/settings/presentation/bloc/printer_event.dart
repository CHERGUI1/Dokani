import 'package:equatable/equatable.dart';

abstract class PrinterEvent extends Equatable {
  const PrinterEvent();

  @override
  List<Object?> get props => [];
}

class InitPrinterEvent extends PrinterEvent {}

class ScanPrintersEvent extends PrinterEvent {}

class ConnectPrinterEvent extends PrinterEvent {
  final String mac;
  final String name;

  const ConnectPrinterEvent({required this.mac, required this.name});

  @override
  List<Object?> get props => [mac, name];
}

class DisconnectPrinterEvent extends PrinterEvent {}

class ChangePaperWidthEvent extends PrinterEvent {
  final int widthMm;

  const ChangePaperWidthEvent(this.widthMm);

  @override
  List<Object?> get props => [widthMm];
}

class TestPrintEvent extends PrinterEvent {
  final String shopName;
  final String title;
  final String message;
  final bool isRtl;

  const TestPrintEvent({
    required this.shopName,
    required this.title,
    required this.message,
    required this.isRtl,
  });

  @override
  List<Object?> get props => [shopName, title, message, isRtl];
}
