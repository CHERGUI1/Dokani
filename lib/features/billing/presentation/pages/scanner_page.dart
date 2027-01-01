import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';
import '../../../../core/localization/app_localizations.dart';

const List<BarcodeFormat> _scannerRetailFormats = [
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.qrCode,
];

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> with WidgetsBindingObserver {
  final MobileScannerController controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
    returnImage: false,
    formats: _scannerRetailFormats,
  );
  bool _isScanned = false;
  bool _isFlashOn = false;
  bool _isRequestingPermission = false;
  bool _permissionDenied = false;
  int _zoomIndex = 0;
  static const List<double> _zoomScales = [0.0, 0.25, 0.5];
  static const List<String> _zoomLabels = ['1x', '1.5x', '2x'];

  // 2-frame consensus filter so we never save a misread barcode on poor cameras
  String? _candidateCode;
  DateTime? _candidateTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCameraSafely();
    });
  }

  Future<void> _startCameraSafely() async {
    if (!mounted) return;
    if (!kIsWeb) {
      if (_isRequestingPermission) return;
      _isRequestingPermission = true;
      PermissionStatus status;
      try {
        status = await Permission.camera.status;
        if (!status.isGranted) {
          status = await Permission.camera.request();
        }
      } catch (_) {
        status = PermissionStatus.granted;
      } finally {
        _isRequestingPermission = false;
      }
      if (!mounted) return;
      if (!status.isGranted) {
        setState(() => _permissionDenied = true);
        return;
      }
      if (_permissionDenied) {
        setState(() => _permissionDenied = false);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
      }
    }

    if (controller.value.isRunning || controller.value.isStarting) return;
    try {
      await controller.start();
    } catch (e) {
      debugPrint('ScannerPage start error: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isRequestingPermission) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (controller.value.isRunning) {
        unawaited(controller.stop());
      }
      if (mounted && _isFlashOn) {
        setState(() => _isFlashOn = false);
      }
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_startCameraSafely());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isScanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    final now = DateTime.now();

    for (final barcode in barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        if (_candidateCode != rawValue ||
            _candidateTime == null ||
            now.difference(_candidateTime!).inMilliseconds > 800) {
          _candidateCode = rawValue;
          _candidateTime = now;
          break;
        }

        _isScanned = true;
        if (!kIsWeb) {
          try {
            final hasVibrator = await Vibration.hasVibrator();
            if (hasVibrator == true) {
              Vibration.vibrate(duration: 80);
            }
          } catch (_) {}
        }

        if (mounted) {
          context.pop(rawValue);
        }
        break;
      }
    }
  }

  void _cycleZoom() {
    setState(() {
      _zoomIndex = (_zoomIndex + 1) % _zoomScales.length;
    });
    if (controller.value.isRunning) {
      unawaited(controller.setZoomScale(_zoomScales[_zoomIndex]).catchError((_) {}));
    }
  }

  Future<void> _showManualInputDialog() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _ScannerManualInputDialog(),
    );
    if (code != null && code.isNotEmpty && mounted) {
      context.pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.tr('alignBarcode'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: _cycleZoom,
            child: Text(
              _zoomLabels[_zoomIndex],
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isFlashOn ? Icons.flashlight_off : Icons.flashlight_on,
              color: _isFlashOn ? Colors.amber[700] : primaryColor,
            ),
            tooltip: context.tr('toggleFlash'),
            onPressed: () {
              if (!controller.value.isRunning) return;
              setState(() => _isFlashOn = !_isFlashOn);
              unawaited(controller.toggleTorch().catchError((_) {}));
            },
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_alt_outlined),
            tooltip: context.tr('manualBarcodeInput'),
            onPressed: _showManualInputDialog,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final scanWindow = Rect.fromCenter(
            center: Offset(
              constraints.maxWidth / 2,
              constraints.maxHeight * 0.42,
            ),
            width: 260,
            height: 170,
          );

          return Stack(
            children: [
              if (_permissionDenied)
                _buildScannerErrorView(
                  context,
                  isPermissionError: true,
                  details: null,
                )
              else
                MobileScanner(
                  controller: controller,
                  scanWindow: scanWindow,
                  tapToFocus: true,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => _buildScannerErrorView(
                    context,
                    isPermissionError: error.errorCode ==
                        MobileScannerErrorCode.permissionDenied,
                    details:
                        '${error.errorCode.name}${error.errorDetails?.message != null ? ': ${error.errorDetails!.message}' : ''}',
                  ),
                ),
              if (!_permissionDenied)
                Positioned.fromRect(
                  rect: scanWindow,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Colors.greenAccent, width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _corner(),
                                _corner(),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _corner(),
                                _corner(),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 40,
                left: 20,
                right: 20,
                child: Column(
                  children: [
                    Text(
                      context.tr('alignBarcode'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isFlashOn
                                ? Colors.amber
                                : Colors.white.withValues(alpha: 0.9),
                            foregroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: Icon(
                            _isFlashOn
                                ? Icons.flashlight_off
                                : Icons.flashlight_on,
                            size: 18,
                            color: _isFlashOn ? Colors.black87 : primaryColor,
                          ),
                          label: Text(
                            _isFlashOn
                                ? context.tr('flashOff')
                                : context.tr('flashOn'),
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            if (!controller.value.isRunning) return;
                            setState(() => _isFlashOn = !_isFlashOn);
                            unawaited(controller.toggleTorch().catchError((_) {}));
                          },
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.9),
                            foregroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Icon(Icons.keyboard_alt_outlined,
                              size: 18),
                          label: Text(
                            context.tr('manualBarcodeInput'),
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          onPressed: _showManualInputDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScannerErrorView(
    BuildContext context, {
    required bool isPermissionError,
    required String? details,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    return Container(
      color: const Color(0xFF1E293B),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_rounded,
                color: Colors.amberAccent, size: 42),
            const SizedBox(height: 12),
            Text(
              isPermissionError
                  ? context.tr('cameraPermissionDenied')
                  : context.tr('cameraErrorTitle'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            if (details != null && details.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                details,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(context.tr('retry')),
                  onPressed: () async {
                    try {
                      await controller.stop();
                    } catch (_) {}
                    await _startCameraSafely();
                  },
                ),
                if (isPermissionError)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    icon: const Icon(Icons.settings, size: 18),
                    label: Text(context.tr('openSettings')),
                    onPressed: () => openAppSettings(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _corner() {
    return Container(
      width: 15,
      height: 15,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}

class _ScannerManualInputDialog extends StatefulWidget {
  const _ScannerManualInputDialog();

  @override
  State<_ScannerManualInputDialog> createState() =>
      _ScannerManualInputDialogState();
}

class _ScannerManualInputDialogState extends State<_ScannerManualInputDialog> {
  final TextEditingController _textController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _textController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.keyboard_alt_outlined, color: primaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('manualBarcodeInput'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _textController,
          autofocus: true,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: context.tr('enterBarcodeHint'),
            prefixIcon: const Icon(Icons.qr_code, color: Colors.grey),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return context.tr('barcodeEmptyError');
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _submit,
          child: Text(context.tr('save')),
        ),
      ],
    );
  }
}
