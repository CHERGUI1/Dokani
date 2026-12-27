import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../domain/repositories/printer_repository.dart';

class PrinterRepositoryImpl implements PrinterRepository {
  static const String _macKey = 'printer_mac';
  static const String _nameKey = 'printer_name';
  static const String _paperKey = 'printer_paper_mm';

  final PrinterHelper _printerHelper = PrinterHelper();

  @override
  Future<List<BluetoothInfo>> scanDevices() async {
    if (await _printerHelper.checkPermission()) {
      return await _printerHelper.getBondedDevices();
    }
    throw Exception('bluetoothPermissionDenied');
  }

  @override
  Future<bool> checkConnectionStatus() async {
    return await _printerHelper.checkConnection();
  }

  @override
  Future<bool> connect(String macAddress) async {
    return await _printerHelper.connect(macAddress);
  }

  @override
  Future<bool> disconnect() async {
    return await _printerHelper.disconnect();
  }

  @override
  String? getSavedPrinterMac() {
    return HiveDatabase.settingsBox.get(_macKey) as String?;
  }

  @override
  String? getSavedPrinterName() {
    return HiveDatabase.settingsBox.get(_nameKey) as String?;
  }

  @override
  int getPaperWidthMm() {
    final stored = HiveDatabase.settingsBox.get(_paperKey, defaultValue: 58);
    return stored == 80 ? 80 : 58;
  }

  @override
  Future<void> savePaperWidthMm(int mm) async {
    await HiveDatabase.settingsBox.put(_paperKey, mm == 80 ? 80 : 58);
  }

  @override
  Future<void> savePrinterData(String mac, String name) async {
    await HiveDatabase.settingsBox.put(_macKey, mac);
    await HiveDatabase.settingsBox.put(_nameKey, name);
  }

  @override
  Future<void> clearPrinterData() async {
    await HiveDatabase.settingsBox.delete(_macKey);
    await HiveDatabase.settingsBox.delete(_nameKey);
  }

  @override
  Future<bool> testPrint({
    required String shopName,
    required String title,
    required String message,
    required bool isRtl,
  }) async {
    return await _printerHelper.printTestReceipt(
      shopName: shopName,
      title: title,
      message: message,
      isRtl: isRtl,
      paperWidthMm: getPaperWidthMm(),
    );
  }
}
