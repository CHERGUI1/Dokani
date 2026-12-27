import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

abstract class PrinterRepository {
  Future<List<BluetoothInfo>> scanDevices();
  Future<bool> checkConnectionStatus();
  Future<bool> connect(String macAddress);
  Future<bool> disconnect();
  String? getSavedPrinterMac();
  String? getSavedPrinterName();
  int getPaperWidthMm();
  Future<void> savePaperWidthMm(int mm);
  Future<void> savePrinterData(String mac, String name);
  Future<void> clearPrinterData();
  Future<bool> testPrint({
    required String shopName,
    required String title,
    required String message,
    required bool isRtl,
  });
}
