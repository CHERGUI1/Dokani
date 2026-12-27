import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class EscPos {
  static const List<int> init = [0x1B, 0x40];
  static const List<int> alignCenter = [0x1B, 0x61, 0x01];
  static const List<int> lineFeed = [0x0A];
  static const List<int> partialCut = [0x1D, 0x56, 0x42, 0x00];
}

class ReceiptLabels {
  final String item;
  final String price;
  final String total;
  final String grandTotal;
  final String currency;
  final bool isRtl;
  final String? invoicePrefix;
  final String? discountLabel;
  final String? paidLabel;
  final String? changeLabel;

  const ReceiptLabels({
    required this.item,
    required this.price,
    required this.total,
    required this.grandTotal,
    required this.currency,
    required this.isRtl,
    this.invoicePrefix,
    this.discountLabel,
    this.paidLabel,
    this.changeLabel,
  });
}

class PrinterHelper {
  static final PrinterHelper _instance = PrinterHelper._internal();
  factory PrinterHelper() => _instance;
  PrinterHelper._internal();

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  Future<bool> checkConnection() async {
    if (kIsWeb) return false;
    try {
      final status = await PrintBluetoothThermal.connectionStatus;
      _isConnected = status;
      return status;
    } catch (_) {
      _isConnected = false;
      return false;
    }
  }

  Future<bool> checkPermission() async {
    if (kIsWeb) return false;
    final statuses = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();

    final connectGranted =
        statuses[Permission.bluetoothConnect]?.isGranted ?? false;
    final scanGranted = statuses[Permission.bluetoothScan]?.isGranted ?? false;

    if (connectGranted && scanGranted) {
      return true;
    }

    // Fallback check for older Android versions where legacy bluetooth status may apply
    final legacyBt = await Permission.bluetooth.status;
    return connectGranted || legacyBt.isGranted;
  }

  Future<List<BluetoothInfo>> getBondedDevices() async {
    if (kIsWeb) return [];
    try {
      final list = await PrintBluetoothThermal.pairedBluetooths;
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<bool> connect(String macAddress) async {
    if (kIsWeb) return false;
    try {
      final alreadyConnected = await checkConnection();
      if (alreadyConnected) {
        await PrintBluetoothThermal.disconnect;
      }
      final result =
          await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
      _isConnected = result;
      return result;
    } catch (_) {
      _isConnected = false;
      return false;
    }
  }

  Future<bool> disconnect() async {
    if (kIsWeb) return false;
    try {
      final result = await PrintBluetoothThermal.disconnect;
      _isConnected = !result;
      return result;
    } catch (_) {
      _isConnected = false;
      return false;
    }
  }

  /// Renders a localized test ticket as a raster image so Arabic & French print cleanly.
  Future<bool> printTestReceipt({
    required String shopName,
    required String title,
    required String message,
    required bool isRtl,
    int paperWidthMm = 58,
  }) async {
    if (!await checkConnection()) return false;

    final width = paperWidthMm == 80 ? 576 : 384;
    final direction = isRtl ? TextDirection.rtl : TextDirection.ltr;
    const double pad = 12;
    final contentWidth = width - (pad * 2);

    final titlePainter = _buildPainter(
      title,
      fontSize: paperWidthMm == 80 ? 28 : 22,
      fontWeight: FontWeight.bold,
      align: TextAlign.center,
      direction: direction,
      maxWidth: contentWidth,
    );
    final shopPainter = _buildPainter(
      shopName,
      fontSize: paperWidthMm == 80 ? 24 : 20,
      fontWeight: FontWeight.w600,
      align: TextAlign.center,
      direction: direction,
      maxWidth: contentWidth,
    );
    final msgPainter = _buildPainter(
      message,
      fontSize: paperWidthMm == 80 ? 20 : 17,
      align: TextAlign.center,
      direction: direction,
      maxWidth: contentWidth,
    );
    final datePainter = _buildPainter(
      DateFormat('dd/MM/yyyy  HH:mm').format(DateTime.now()),
      fontSize: 16,
      align: TextAlign.center,
      direction: TextDirection.ltr,
      maxWidth: contentWidth,
    );

    final totalHeight = (pad +
            titlePainter.height +
            10 +
            shopPainter.height +
            16 +
            msgPainter.height +
            10 +
            datePainter.height +
            pad +
            8)
        .ceil();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), totalHeight.toDouble()),
      Paint()..color = Colors.white,
    );

    double y = pad;
    titlePainter.paint(canvas, Offset(pad, y));
    y += titlePainter.height + 10;

    shopPainter.paint(canvas, Offset(pad, y));
    y += shopPainter.height + 8;

    _drawDashedLine(canvas, y, width.toDouble(), pad);
    y += 10;

    msgPainter.paint(canvas, Offset(pad, y));
    y += msgPainter.height + 10;

    datePainter.paint(canvas, Offset(pad, y));

    final image = await recorder.endRecording().toImage(width, totalHeight);
    try {
      return await _printRasterImage(image);
    } finally {
      image.dispose();
    }
  }

  /// Renders a full itemized receipt as a 1-bit ESC/POS raster bitmap.
  /// Works reliably with Arabic (RTL + connected letters) & French on 58mm/80mm printers.
  Future<bool> printReceipt({
    required String shopName,
    required String address1,
    required String address2,
    required String phone,
    required List<Map<String, dynamic>> items,
    required double total,
    double discountAmount = 0.0,
    required String footer,
    required ReceiptLabels labels,
    int paperWidthMm = 58,
    int? invoiceNumber,
    double amountPaid = 0.0,
    double changeGiven = 0.0,
  }) async {
    if (!await checkConnection()) return false;

    final width = paperWidthMm == 80 ? 576 : 384;
    final isWide = paperWidthMm == 80;
    final direction = labels.isRtl ? TextDirection.rtl : TextDirection.ltr;
    const double pad = 10;
    final contentWidth = width - (pad * 2);

    final double titleSize = isWide ? 32 : 26;
    final double bodySize = isWide ? 22 : 18;
    final double smallSize = isWide ? 19 : 16;
    final double totalSize = isWide ? 28 : 23;

    // Column widths
    final double itemColWidth = contentWidth * 0.50;
    final double priceColWidth = contentWidth * 0.24;
    final double totalColWidth = contentWidth * 0.26;

    // 1. Measure all painters first
    final headerPainters = <TextPainter>[];
    if (shopName.trim().isNotEmpty) {
      headerPainters.add(_buildPainter(
        shopName.trim(),
        fontSize: titleSize,
        fontWeight: FontWeight.bold,
        align: TextAlign.center,
        direction: direction,
        maxWidth: contentWidth,
      ));
    }
    if (address1.trim().isNotEmpty) {
      headerPainters.add(_buildPainter(
        address1.trim(),
        fontSize: smallSize,
        align: TextAlign.center,
        direction: direction,
        maxWidth: contentWidth,
      ));
    }
    if (address2.trim().isNotEmpty) {
      headerPainters.add(_buildPainter(
        address2.trim(),
        fontSize: smallSize,
        align: TextAlign.center,
        direction: direction,
        maxWidth: contentWidth,
      ));
    }
    if (phone.trim().isNotEmpty) {
      headerPainters.add(_buildPainter(
        phone.trim(),
        fontSize: smallSize,
        align: TextAlign.center,
        direction: TextDirection.ltr,
        maxWidth: contentWidth,
      ));
    }
    final dateText = invoiceNumber != null && invoiceNumber > 0
        ? '${labels.invoicePrefix ?? '#'}#$invoiceNumber  ·  ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}'
        : DateFormat('dd/MM/yyyy  HH:mm').format(DateTime.now());
    final datePainter = _buildPainter(
      dateText,
      fontSize: smallSize,
      align: TextAlign.center,
      direction: TextDirection.ltr,
      maxWidth: contentWidth,
    );

    // Table headers
    final thItem = _buildPainter(
      labels.item,
      fontSize: smallSize,
      fontWeight: FontWeight.bold,
      align: labels.isRtl ? TextAlign.right : TextAlign.left,
      direction: direction,
      maxWidth: itemColWidth,
    );
    final thPrice = _buildPainter(
      labels.price,
      fontSize: smallSize,
      fontWeight: FontWeight.bold,
      align: TextAlign.center,
      direction: direction,
      maxWidth: priceColWidth,
    );
    final thTotal = _buildPainter(
      labels.total,
      fontSize: smallSize,
      fontWeight: FontWeight.bold,
      align: labels.isRtl ? TextAlign.left : TextAlign.right,
      direction: direction,
      maxWidth: totalColWidth,
    );
    final thHeight = _max3(thItem.height, thPrice.height, thTotal.height);

    // Item rows
    final rowPainters = <({
      TextPainter name,
      TextPainter price,
      TextPainter total,
      double height,
    })>[];

    for (final item in items) {
      final name = item['name'].toString();
      final qty = item['qty'].toString();
      final priceVal = (item['price'] as num).toDouble();
      final totalVal = (item['total'] as num).toDouble();

      final nameP = _buildPainter(
        '$qty × $name',
        fontSize: bodySize,
        align: labels.isRtl ? TextAlign.right : TextAlign.left,
        direction: direction,
        maxWidth: itemColWidth,
      );
      final priceP = _buildPainter(
        priceVal.toStringAsFixed(2),
        fontSize: smallSize,
        align: TextAlign.center,
        direction: TextDirection.ltr,
        maxWidth: priceColWidth,
      );
      final totalP = _buildPainter(
        totalVal.toStringAsFixed(2),
        fontSize: bodySize,
        fontWeight: FontWeight.bold,
        align: labels.isRtl ? TextAlign.left : TextAlign.right,
        direction: TextDirection.ltr,
        maxWidth: totalColWidth,
      );
      rowPainters.add((
        name: nameP,
        price: priceP,
        total: totalP,
        height: _max3(nameP.height, priceP.height, totalP.height),
      ));
    }

    // Discount line (only when discount > 0)
    final discountPainter = discountAmount > 0
        ? _buildPainter(
            '${labels.discountLabel ?? 'Remise'}: -${discountAmount.toStringAsFixed(2)} ${labels.currency}',
            fontSize: smallSize,
            fontWeight: FontWeight.w600,
            align: labels.isRtl ? TextAlign.left : TextAlign.right,
            direction: direction,
            maxWidth: contentWidth,
          )
        : null;

    // Grand total row
    final gtLabelPainter = _buildPainter(
      labels.grandTotal,
      fontSize: totalSize,
      fontWeight: FontWeight.bold,
      align: labels.isRtl ? TextAlign.right : TextAlign.left,
      direction: direction,
      maxWidth: contentWidth * 0.55,
    );
    final gtAmountPainter = _buildPainter(
      '${total.toStringAsFixed(2)} ${labels.currency}',
      fontSize: totalSize,
      fontWeight: FontWeight.bold,
      align: labels.isRtl ? TextAlign.left : TextAlign.right,
      direction: TextDirection.ltr,
      maxWidth: contentWidth * 0.45,
    );
    final gtHeight = gtLabelPainter.height > gtAmountPainter.height
        ? gtLabelPainter.height
        : gtAmountPainter.height;

    final paidPainter = amountPaid > 0
        ? _buildPainter(
            '${labels.paidLabel ?? 'Payé'}: ${amountPaid.toStringAsFixed(2)} ${labels.currency}   |   ${labels.changeLabel ?? 'Monnaie'}: ${changeGiven.toStringAsFixed(2)} ${labels.currency}',
            fontSize: smallSize - 1,
            align: TextAlign.center,
            direction: direction,
            maxWidth: contentWidth,
          )
        : null;

    final footerPainter = footer.trim().isNotEmpty
        ? _buildPainter(
            footer.trim(),
            fontSize: smallSize,
            align: TextAlign.center,
            direction: direction,
            maxWidth: contentWidth,
          )
        : null;

    // Calculate total canvas height
    double heightCalc = pad;
    for (final p in headerPainters) {
      heightCalc += p.height + 4;
    }
    heightCalc += datePainter.height + 16; // divider
    heightCalc += thHeight + 14; // divider
    for (final row in rowPainters) {
      heightCalc += row.height + 8;
    }
    heightCalc += 14; // divider
    if (discountPainter != null) {
      heightCalc += discountPainter.height + 6;
    }
    heightCalc += gtHeight + 16;
    if (paidPainter != null) {
      heightCalc += paidPainter.height + 10;
    }
    if (footerPainter != null) {
      heightCalc += footerPainter.height + 14;
    }
    heightCalc += pad;

    final totalHeight = heightCalc.ceil();

    // 2. Render to Canvas
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), totalHeight.toDouble()),
      Paint()..color = Colors.white,
    );

    double y = pad;
    for (final p in headerPainters) {
      p.paint(canvas, Offset(pad, y));
      y += p.height + 4;
    }
    datePainter.paint(canvas, Offset(pad, y));
    y += datePainter.height + 8;

    _drawDashedLine(canvas, y, width.toDouble(), pad);
    y += 8;

    // Column X offsets depending on RTL/LTR
    final double itemX =
        labels.isRtl ? pad + totalColWidth + priceColWidth : pad;
    final double priceX =
        labels.isRtl ? pad + totalColWidth : pad + itemColWidth;
    final double totalX =
        labels.isRtl ? pad : pad + itemColWidth + priceColWidth;

    thItem.paint(canvas, Offset(itemX, y));
    thPrice.paint(canvas, Offset(priceX, y));
    thTotal.paint(canvas, Offset(totalX, y));
    y += thHeight + 6;

    _drawDashedLine(canvas, y, width.toDouble(), pad);
    y += 8;

    for (final row in rowPainters) {
      row.name.paint(canvas, Offset(itemX, y));
      row.price.paint(canvas, Offset(priceX, y));
      row.total.paint(canvas, Offset(totalX, y));
      y += row.height + 8;
    }

    _drawDashedLine(canvas, y, width.toDouble(), pad);
    y += 10;

    if (discountPainter != null) {
      discountPainter.paint(canvas, Offset(pad, y));
      y += discountPainter.height + 6;
    }

    if (labels.isRtl) {
      gtAmountPainter.paint(canvas, Offset(pad, y));
      gtLabelPainter.paint(canvas, Offset(pad + contentWidth * 0.45, y));
    } else {
      gtLabelPainter.paint(canvas, Offset(pad, y));
      gtAmountPainter.paint(canvas, Offset(pad + contentWidth * 0.55, y));
    }
    y += gtHeight + 10;

    if (paidPainter != null) {
      paidPainter.paint(canvas, Offset(pad, y));
      y += paidPainter.height + 10;
    } else {
      y += 4;
    }

    if (footerPainter != null) {
      footerPainter.paint(canvas, Offset(pad, y));
    }

    final image = await recorder.endRecording().toImage(width, totalHeight);
    try {
      return await _printRasterImage(image);
    } finally {
      image.dispose();
    }
  }

  TextPainter _buildPainter(
    String text, {
    required double fontSize,
    required TextAlign align,
    required TextDirection direction,
    required double maxWidth,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.black,
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: 1.25,
        ),
      ),
      textAlign: align,
      textDirection: direction,
    );
    painter.layout(minWidth: maxWidth, maxWidth: maxWidth);
    return painter;
  }

  void _drawDashedLine(Canvas canvas, double y, double width, double pad) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2;
    const double dashWidth = 8;
    const double dashSpace = 5;
    double x = pad;
    final double endX = width - pad;
    while (x < endX) {
      final nextX = (x + dashWidth) < endX ? (x + dashWidth) : endX;
      canvas.drawLine(Offset(x, y), Offset(nextX, y), paint);
      x += dashWidth + dashSpace;
    }
  }

  double _max3(double a, double b, double c) {
    final ab = a > b ? a : b;
    return ab > c ? ab : c;
  }

  Future<bool> _printRasterImage(ui.Image image) async {
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return false;

    final rgba = byteData.buffer.asUint8List();
    final width = image.width;
    final height = image.height;
    final widthBytes = (width + 7) ~/ 8;

    // Initialize printer and center raster output
    await PrintBluetoothThermal.writeBytes([
      ...EscPos.init,
      ...EscPos.alignCenter,
    ]);

    // Print in vertical slices to avoid overflowing small Bluetooth printer buffers
    const int sliceMaxHeight = 120;
    for (int startY = 0; startY < height; startY += sliceMaxHeight) {
      final sliceHeight = (startY + sliceMaxHeight <= height)
          ? sliceMaxHeight
          : (height - startY);

      final builder = BytesBuilder(copy: false);
      // GS v 0 m xL xH yL yH
      builder.add([
        0x1D,
        0x76,
        0x30,
        0x00,
        widthBytes & 0xFF,
        (widthBytes >> 8) & 0xFF,
        sliceHeight & 0xFF,
        (sliceHeight >> 8) & 0xFF,
      ]);

      final rowBuffer = Uint8List(widthBytes);
      for (int y = startY; y < startY + sliceHeight; y++) {
        rowBuffer.fillRange(0, widthBytes, 0);
        final rowStart = y * width * 4;
        for (int x = 0; x < width; x++) {
          final px = rowStart + (x * 4);
          final alpha = rgba[px + 3];
          if (alpha >= 128) {
            final lum =
                0.299 * rgba[px] + 0.587 * rgba[px + 1] + 0.114 * rgba[px + 2];
            if (lum < 165) {
              rowBuffer[x >> 3] |= (0x80 >> (x & 7));
            }
          }
        }
        builder.add(rowBuffer);
      }

      final ok = await PrintBluetoothThermal.writeBytes(builder.takeBytes());
      if (!ok) return false;
      await Future.delayed(const Duration(milliseconds: 30));
    }

    // Paper feed + partial cut (safely ignored if printer has no cutter)
    await PrintBluetoothThermal.writeBytes([
      ...EscPos.lineFeed,
      ...EscPos.lineFeed,
      ...EscPos.lineFeed,
      ...EscPos.lineFeed,
      ...EscPos.partialCut,
    ]);

    return true;
  }
}
