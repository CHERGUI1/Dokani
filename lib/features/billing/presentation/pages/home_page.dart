import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../billing/presentation/bloc/billing_bloc.dart';
import '../../../product/presentation/bloc/product_bloc.dart';
import '../../../product/domain/entities/product.dart';
import '../../../sales/presentation/bloc/sales_bloc.dart';
import '../../../sales/presentation/bloc/sales_state.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/product_thumbnail.dart';
import '../../domain/entities/cart_item.dart';

/// Retail barcode formats with mandatory mathematical checksums.
/// Excludes checksum-less formats (ITF, Codabar, Code-39) that can misread
/// 1-2 digits on blurry/low-light phone cameras.
const List<BarcodeFormat> _checksumBarcodeFormats = [
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
  BarcodeFormat.qrCode,
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final MobileScannerController _scannerController = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 250,
    returnImage: false,
    autoZoom: true,
    formats: _checksumBarcodeFormats,
  );

  bool _isCameraOn = !kIsWeb;
  bool _isFlashOn = false;
  bool _isRouteActive = true;
  bool _isRequestingPermission = false;
  bool _cameraPermissionPermanentlyDenied = false;
  int _zoomLevelIndex = 0; // 0 => 1x (0.0), 1 => 1.5x (0.25), 2 => 2x (0.5)
  static const List<double> _zoomScales = [0.0, 0.25, 0.5];
  static const List<String> _zoomLabels = ['1x', '1.5x', '2x'];

  // Cooldown mapping to prevent rapid firing of the same barcode
  final Map<String, DateTime> _lastScanTimes = {};

  // Non-blocking floating toast state (never covers the bottom Checkout button)
  Timer? _toastTimer;
  String? _toastMessage;
  Color _toastColor = Colors.red;
  String? _toastMissingBarcode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb && _isCameraOn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startCameraSafely();
      });
    }
  }

  Future<void> _startCameraSafely() async {
    if (!mounted || !_isRouteActive || !_isCameraOn) return;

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

      if (!mounted || !_isRouteActive || !_isCameraOn) return;

      if (!status.isGranted) {
        setState(() {
          _cameraPermissionPermanentlyDenied =
              status.isPermanentlyDenied || status.isRestricted;
        });
        return;
      }

      if (_cameraPermissionPermanentlyDenied) {
        setState(() => _cameraPermissionPermanentlyDenied = false);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || !_isRouteActive || !_isCameraOn) return;
      }
    }

    if (_scannerController.value.isRunning ||
        _scannerController.value.isStarting) {
      return;
    }

    try {
      await _scannerController.start();
      if (mounted && _zoomLevelIndex > 0 && _scannerController.value.isRunning) {
        await _scannerController.setZoomScale(_zoomScales[_zoomLevelIndex]);
      }
    } catch (e) {
      debugPrint('MobileScanner start error: $e');
    }
  }

  Future<void> _restartCamera() async {
    try {
      await _scannerController.stop();
    } catch (_) {}
    await _startCameraSafely();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isRouteActive || !_isCameraOn || _isRequestingPermission) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_scannerController.value.isRunning) {
        unawaited(_scannerController.stop());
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
    _toastTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    super.dispose();
  }

  void _showTopToast({
    required String message,
    required Color color,
    String? missingBarcode,
    Duration duration = const Duration(milliseconds: 2800),
  }) {
    _toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _toastMessage = message;
      _toastColor = color;
      _toastMissingBarcode = missingBarcode;
    });
    _toastTimer = Timer(duration, _dismissTopToast);
  }

  void _dismissTopToast() {
    _toastTimer?.cancel();
    if (!mounted || _toastMessage == null) return;
    setState(() {
      _toastMessage = null;
      _toastMissingBarcode = null;
    });
  }

  Future<void> _vibrate({int duration = 60}) async {
    if (kIsWeb) return;
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: duration);
      }
    } catch (_) {}
  }

  void _onDetect(BarcodeCapture capture) async {
    if (!_isRouteActive || !_isCameraOn) return;
    final List<Barcode> barcodes = capture.barcodes;
    final now = DateTime.now();

    for (final barcode in barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        final lastScan = _lastScanTimes[rawValue];
        if (lastScan != null && now.difference(lastScan).inSeconds < 2) {
          continue;
        }

        _lastScanTimes[rawValue] = now;

        await _vibrate(duration: 80);

        if (mounted) {
          context.read<BillingBloc>().add(ScanBarcodeEvent(rawValue));
        }
        break;
      }
    }
  }

  Future<T?> _pushRoute<T>(String path, {Object? extra}) async {
    _dismissTopToast();
    _isRouteActive = false;
    if (_isFlashOn) {
      setState(() => _isFlashOn = false);
    }
    try {
      await _scannerController.stop();
    } catch (_) {}
    if (!mounted) return null;
    final result = await context.push<T>(path, extra: extra);
    _isRouteActive = true;
    if (_isCameraOn && mounted) {
      await _startCameraSafely();
    }
    return result;
  }

  Future<void> _openQuickAddForMissingBarcode(String missingBarcode) async {
    final created = await _pushRoute<Product>(
      '/products/add',
      extra: missingBarcode,
    );
    if (created != null && mounted) {
      await _handleProductTap(context, created, showAddedSnackbar: true);
    }
  }

  void _cycleZoom() {
    setState(() {
      _zoomLevelIndex = (_zoomLevelIndex + 1) % _zoomScales.length;
    });
    if (_scannerController.value.isRunning) {
      unawaited(
        _scannerController
            .setZoomScale(_zoomScales[_zoomLevelIndex])
            .catchError((_) {}),
      );
    }
  }

  Future<void> _handleProductTap(BuildContext context, Product product,
      {bool showAddedSnackbar = false}) async {
    if (product.isWeighted) {
      final qty = await showDialog<double>(
        context: context,
        builder: (_) => _WeightAmountDialog(product: product),
      );
      if (qty != null && qty > 0 && context.mounted) {
        await _vibrate();
        if (!context.mounted) return;
        context
            .read<BillingBloc>()
            .add(AddProductToCartEvent(product, quantity: qty));
        if (showAddedSnackbar) {
          _showAddedBanner(context, product.name);
        }
      }
    } else {
      await _vibrate();
      if (!context.mounted) return;
      context.read<BillingBloc>().add(AddProductToCartEvent(product));
      if (showAddedSnackbar) {
        _showAddedBanner(context, product.name);
      }
    }
  }

  void _showAddedBanner(BuildContext context, String name) {
    _showTopToast(
      message: '${context.tr('productAddedToCart')}: $name',
      color: Colors.green.shade700,
      duration: const Duration(milliseconds: 1400),
    );
  }

  Future<void> _showQuickAmountDialog(BuildContext context) async {
    final result = await showDialog<({String label, double amount})>(
      context: context,
      builder: (_) => const _QuickAmountDialog(),
    );
    if (result != null && result.amount > 0 && context.mounted) {
      await _vibrate();
      if (!context.mounted) return;
      context.read<BillingBloc>().add(
            AddQuickAmountSaleEvent(
              label: result.label,
              amount: result.amount,
            ),
          );
    }
  }

  Future<void> _showManualBarcodeDialog(BuildContext context) async {
    final barcode = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualBarcodeDialog(),
    );
    if (barcode != null && barcode.isNotEmpty && context.mounted) {
      await _vibrate(duration: 80);
      if (context.mounted) {
        context.read<BillingBloc>().add(ScanBarcodeEvent(barcode));
      }
    }
  }

  void _confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(context.tr('clearCartTitle')),
          content: Text(context.tr('clearCartMessage')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                context.tr('cancel'),
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            TextButton(
              onPressed: () {
                context.read<BillingBloc>().add(ClearCartEvent());
                Navigator.pop(dialogContext);
              },
              child: Text(
                context.tr('clear'),
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showProductSearchModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return _ProductSearchSheet(
          onProductSelected: (Product product) async {
            if (product.isWeighted) {
              Navigator.pop(modalContext);
              if (context.mounted) {
                await _handleProductTap(context, product,
                    showAddedSnackbar: true);
              }
            } else {
              await _handleProductTap(context, product,
                  showAddedSnackbar: true);
            }
          },
        );
      },
    );
  }

  String _resolveErrorMessage(BuildContext context, String rawError) {
    if (rawError.startsWith('barcodeNotFound:')) {
      final code = rawError.substring('barcodeNotFound:'.length);
      return '${context.tr('barcodeNotFound')}: $code';
    }
    return context.tr(rawError);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final scannerHeight = (screenHeight * 0.36).clamp(220.0, 340.0);

    return Scaffold(
      body: MultiBlocListener(
        listeners: [
          BlocListener<BillingBloc, BillingState>(
            listenWhen: (previous, current) =>
                previous.errorVersion != current.errorVersion &&
                current.error != null,
            listener: (context, state) {
              if (state.error != null && !state.saleSuccess) {
                final isWarning = state.error == 'stockWarning' ||
                    state.error == 'outOfStockWarning';
                final isNotFound = state.error!.startsWith('barcodeNotFound:');
                final missingCode = isNotFound
                    ? state.error!.substring('barcodeNotFound:'.length)
                    : null;

                _showTopToast(
                  message: _resolveErrorMessage(context, state.error!),
                  color: isWarning ? Colors.orange.shade800 : Colors.red.shade700,
                  missingBarcode: isNotFound ? missingCode : null,
                  duration: Duration(milliseconds: isNotFound ? 3000 : 2400),
                );
              }
            },
          ),
          BlocListener<BillingBloc, BillingState>(
            listenWhen: (previous, current) =>
                previous.pendingWeightedVersion !=
                    current.pendingWeightedVersion &&
                current.pendingWeightedProduct != null,
            listener: (context, state) async {
              final product = state.pendingWeightedProduct!;
              context
                  .read<BillingBloc>()
                  .add(ClearPendingWeightedProductEvent());
              await _handleProductTap(context, product);
            },
          ),
        ],
        child: Stack(
          children: [
            // SCANNER VIEW (TOP)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: scannerHeight,
              child: _buildScannerSection(),
            ),

            // BOTTOM PANEL (OVERLAP)
            Positioned(
              top: scannerHeight - 24,
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomPanel(),
            ),

            // NON-BLOCKING FLOATING SCANNER TOAST (never covers Checkout button)
            Positioned(
              top: scannerHeight - 62,
              left: 12,
              right: 12,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _toastMessage == null
                    ? const SizedBox.shrink()
                    : Material(
                        key: ValueKey(_toastMessage),
                        color: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _toastColor,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _toastMessage!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (_toastMissingBarcode != null) ...[
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    final code = _toastMissingBarcode!;
                                    _dismissTopToast();
                                    _openQuickAddForMissingBarcode(code);
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.28),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      context.tr('quickAddAction'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: _dismissTopToast,
                                borderRadius: BorderRadius.circular(12),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close,
                                    color: Colors.white70,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet:
          BlocBuilder<BillingBloc, BillingState>(builder: (context, state) {
        return PrimaryButton(
          onPressed: state.cartItems.isEmpty
              ? null
              : () => _pushRoute('/checkout'),
          icon: Icons.receipt_long,
          label: context.tr('reviewOrder'),
        );
      }),
    );
  }

  Widget _buildScannerSection() {
    return Container(
      color: Colors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final topPadding = MediaQuery.of(context).padding.top;
          final availableHeight = constraints.maxHeight - topPadding - 36;
          final frameWidth = (availableHeight * 0.85).clamp(150.0, 240.0);
          final frameHeight = (frameWidth * 0.58).clamp(90.0, 140.0);
          final centerY =
              topPadding + 52 + ((constraints.maxHeight - topPadding - 70) / 2);
          final scanWindow = Rect.fromCenter(
            center: Offset(constraints.maxWidth / 2, centerY),
            width: frameWidth,
            height: frameHeight,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              if (_isCameraOn)
                _cameraPermissionPermanentlyDenied
                    ? _buildCameraErrorState(
                        isPermissionError: true,
                        details: null,
                      )
                    : MobileScanner(
                        controller: _scannerController,
                        tapToFocus: true,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) {
                          return _buildCameraErrorState(
                            isPermissionError: error.errorCode ==
                                MobileScannerErrorCode.permissionDenied,
                            details:
                                '${error.errorCode.name}${error.errorDetails?.message != null ? ': ${error.errorDetails!.message}' : ''}',
                          );
                        },
                      )
              else
                _buildCameraOffState(),

              // Top Action Bar
              Positioned(
                top: topPadding + 8,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        _buildOverlayButton(
                          icon:
                              _isCameraOn ? Icons.videocam : Icons.videocam_off,
                          onPressed: () {
                            final nextOn = !_isCameraOn;
                            setState(() {
                              _isCameraOn = nextOn;
                              if (!nextOn) _isFlashOn = false;
                            });
                            if (nextOn) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                _startCameraSafely();
                              });
                            } else {
                              unawaited(
                                _scannerController.stop().catchError((_) {}),
                              );
                            }
                          },
                        ),
                        if (_isCameraOn) ...[
                          const SizedBox(width: 6),
                          _buildOverlayButton(
                            icon: _isFlashOn
                                ? Icons.flashlight_off
                                : Icons.flashlight_on,
                            color: _isFlashOn
                                ? Colors.amber.withValues(alpha: 0.85)
                                : null,
                            onPressed: () {
                              if (!_scannerController.value.isRunning) return;
                              setState(() => _isFlashOn = !_isFlashOn);
                              unawaited(
                                _scannerController
                                    .toggleTorch()
                                    .catchError((_) {}),
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildZoomPill(),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        _buildOverlayButton(
                          icon: Icons.menu_book_rounded,
                          onPressed: () => _pushRoute('/credits'),
                        ),
                        const SizedBox(width: 6),
                        _buildOverlayButton(
                          icon: Icons.bar_chart_rounded,
                          onPressed: () => _pushRoute('/sales'),
                        ),
                        const SizedBox(width: 6),
                        _buildOverlayButton(
                          icon: Icons.search,
                          onPressed: () => _showProductSearchModal(context),
                        ),
                        const SizedBox(width: 6),
                        _buildOverlayButton(
                          icon: Icons.keyboard_alt_outlined,
                          onPressed: () => _showManualBarcodeDialog(context),
                        ),
                        const SizedBox(width: 6),
                        _buildOverlayButton(
                          icon: Icons.settings,
                          onPressed: () => _pushRoute('/settings'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Central Overlay Bounding Box matching scanWindow
              if (_isCameraOn && !_cameraPermissionPermanentlyDenied)
                Positioned.fromRect(
                  rect: scanWindow,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white24, width: 1.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Stack(
                        children: [
                          _buildCorner(Alignment.topLeft),
                          _buildCorner(Alignment.topRight),
                          _buildCorner(Alignment.bottomLeft),
                          _buildCorner(Alignment.bottomRight),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildZoomPill() {
    return GestureDetector(
      onTap: _cycleZoom,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: _zoomLevelIndex > 0
              ? Colors.greenAccent.withValues(alpha: 0.25)
              : Colors.black54,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _zoomLevelIndex > 0 ? Colors.greenAccent : Colors.white24,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          _zoomLabels[_zoomLevelIndex],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCameraOffState() {
    final primaryColor = Theme.of(context).primaryColor;
    return Container(
      color: const Color(0xFF1E293B),
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 42),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFF334155),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.videocam_off,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('cameraOffTitle'),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                    ),
                    icon: const Icon(Icons.videocam, size: 17),
                    label: Text(
                      context.tr('turnOnCamera'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    onPressed: () {
                      setState(() => _isCameraOn = true);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _startCameraSafely();
                      });
                    },
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.search, size: 17),
                    label: Text(
                      context.tr('searchProduct'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _showProductSearchModal(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraErrorState({
    required bool isPermissionError,
    required String? details,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    return Container(
      color: const Color(0xFF1E293B),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 48,
        bottom: 24,
        left: 16,
        right: 16,
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_rounded,
                  color: Colors.amberAccent, size: 28),
              const SizedBox(height: 6),
              Text(
                isPermissionError
                    ? context.tr('cameraPermissionDenied')
                    : context.tr('cameraErrorTitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (details != null && details.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  details,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.refresh, size: 15),
                    label: Text(
                      context.tr('retry'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    onPressed: _restartCamera,
                  ),
                  if (isPermissionError)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.settings, size: 15),
                      label: Text(
                        context.tr('openSettings'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () => openAppSettings(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayButton(
      {required IconData icon, required VoidCallback onPressed, Color? color}) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color ?? Colors.black54,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: Colors.white, size: 19),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildCorner(Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          border: Border(
            top: (alignment == Alignment.topLeft ||
                    alignment == Alignment.topRight)
                ? const BorderSide(color: Colors.greenAccent, width: 3.5)
                : BorderSide.none,
            bottom: (alignment == Alignment.bottomLeft ||
                    alignment == Alignment.bottomRight)
                ? const BorderSide(color: Colors.greenAccent, width: 3.5)
                : BorderSide.none,
            left: (alignment == Alignment.topLeft ||
                    alignment == Alignment.bottomLeft)
                ? const BorderSide(color: Colors.greenAccent, width: 3.5)
                : BorderSide.none,
            right: (alignment == Alignment.topRight ||
                    alignment == Alignment.bottomRight)
                ? const BorderSide(color: Colors.greenAccent, width: 3.5)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    final primaryColor = Theme.of(context).primaryColor;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 15, offset: Offset(0, -5))
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          BlocBuilder<BillingBloc, BillingState>(
            builder: (context, state) {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('scannedItems'),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${state.cartItems.length} ${context.tr('itemsTotal')}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: Icon(Icons.search,
                                color: primaryColor, size: 22),
                            tooltip: context.tr('searchProduct'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _showProductSearchModal(context),
                          ),
                          if (state.cartItems.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.delete_sweep_outlined,
                                  color: Colors.red, size: 22),
                              tooltip: context.tr('clearCartTitle'),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _confirmClearCart(context),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          context.tr('totalPrice'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '${state.totalAmount.toStringAsFixed(2)} ${context.tr('currency')}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // Quick Sell Strip (Free Amount + Pinned/No-Barcode Items)
          _buildQuickSellStrip(context),

          const Divider(height: 1),

          // Cart List
          Expanded(
            child: BlocBuilder<BillingBloc, BillingState>(
              builder: (context, state) {
                if (state.cartItems.isEmpty) {
                  return _buildEmptyCart();
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(
                      left: 15, right: 15, top: 12, bottom: 110),
                  itemCount: state.cartItems.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = state.cartItems[index];
                    return _buildCartItemCard(context, item);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSellStrip(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    return BlocBuilder<ProductBloc, ProductState>(
      builder: (context, productState) {
        return BlocBuilder<SalesBloc, SalesState>(
          builder: (context, salesState) {
            final pinnedItems =
                productState.products.where((p) => p.isQuickItem).toList();
            final pinnedIds = pinnedItems.map((p) => p.id).toSet();

            // Automatically compute top-selling catalog products not already pinned
            final catalogById = {
              for (final p in productState.products) p.id: p,
            };
            final soldCounts = <String, double>{};
            for (final sale in salesState.allSales) {
              if (sale.isCancelled) continue;
              for (final item in sale.items) {
                if (item.isQuickSale || pinnedIds.contains(item.productId)) {
                  continue;
                }
                if (catalogById.containsKey(item.productId)) {
                  soldCounts[item.productId] =
                      (soldCounts[item.productId] ?? 0.0) + item.quantity;
                }
              }
            }

            final autoTopIds = soldCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            final autoTopItems = autoTopIds
                .take(6)
                .map((e) => catalogById[e.key]!)
                .toList();

            return SizedBox(
              height: 54,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                children: [
                  // 1. Free-amount Quick Sale Pill
                  Material(
                    color: const Color(0xFFEA580C),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => _showQuickAmountDialog(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(Icons.bolt_rounded,
                                size: 16, color: Colors.white),
                            const SizedBox(width: 5),
                            Text(
                              context.tr('quickSale'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 2. Manually Pinned Quick Items
                  ...pinnedItems.map(
                    (product) => _buildQuickProductPill(
                      context,
                      product: product,
                      icon: product.isWeighted
                          ? Icons.scale_outlined
                          : Icons.push_pin_rounded,
                      color: primaryColor,
                    ),
                  ),
                  // 3. Auto Top-Selling Products (Flame badge)
                  ...autoTopItems.map(
                    (product) => _buildQuickProductPill(
                      context,
                      product: product,
                      icon: Icons.local_fire_department_rounded,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickProductPill(
    BuildContext context, {
    required Product product,
    required IconData icon,
    required Color color,
  }) {
    final unitSuffix = product.isWeighted ? '/${context.tr('unitKg')}' : '';
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _handleProductTap(context, product),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: color.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(
                  '${product.name} · ${product.price.toStringAsFixed(2)}$unitSuffix',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCart() {
    final primaryColor = Theme.of(context).primaryColor;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child:
                  Icon(Icons.shopping_basket, size: 34, color: Colors.grey[300]),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr('emptyCartTitle'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                context.tr('emptyCartSubtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              icon: Icon(Icons.keyboard_alt_outlined, color: primaryColor),
              label: Text(
                context.tr('manualBarcodeInput'),
                style:
                    TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showManualBarcodeDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItemCard(BuildContext context, CartItem item) {
    final primaryColor = Theme.of(context).primaryColor;
    final step = item.product.isWeighted ? 0.25 : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (item.product.imageUrl.isNotEmpty) ...[
            ProductThumbnail(
              productId: item.product.id,
              imageUrl: item.product.imageUrl,
              size: 42,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (item.isQuickAmount)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Icon(Icons.bolt_rounded,
                            size: 16, color: Colors.orange[700]),
                      )
                    else if (item.product.isWeighted)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Icon(Icons.scale_outlined,
                            size: 15, color: primaryColor),
                      ),
                    Expanded(
                      child: Text(
                        item.product.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      '${item.product.price.toStringAsFixed(2)} ${context.tr('currency')}${item.product.isWeighted ? '/${context.tr('unitKg')}' : ''}',
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                          color: Colors.grey[600]),
                    ),
                    Text(
                      '= ${item.total.toStringAsFixed(2)} ${context.tr('currency')}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: primaryColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _circularIconButton(
                  icon: item.quantity > step
                      ? Icons.remove
                      : Icons.delete_outline,
                  iconColor: item.quantity > step ? null : Colors.red[400],
                  onPressed: () {
                    final next = item.quantity - step;
                    if (next > 0.001) {
                      context
                          .read<BillingBloc>()
                          .add(UpdateQuantityEvent(item.product.id, next));
                    } else {
                      context
                          .read<BillingBloc>()
                          .add(RemoveProductFromCartEvent(item.product.id));
                    }
                  },
                ),
                InkWell(
                  onTap: item.product.isWeighted
                      ? () async {
                          final newQty = await showDialog<double>(
                            context: context,
                            builder: (_) => _WeightAmountDialog(
                              product: item.product,
                              initialKg: item.quantity,
                            ),
                          );
                          if (newQty != null && newQty > 0 && context.mounted) {
                            context.read<BillingBloc>().add(
                                  UpdateQuantityEvent(item.product.id, newQty),
                                );
                          }
                        }
                      : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 38),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      item.formattedQuantity(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: item.product.isWeighted ? 12 : 14,
                        color: item.product.isWeighted
                            ? primaryColor
                            : Colors.black87,
                      ),
                    ),
                  ),
                ),
                if (!item.isQuickAmount)
                  _circularIconButton(
                    icon: Icons.add,
                    onPressed: () {
                      context.read<BillingBloc>().add(UpdateQuantityEvent(
                          item.product.id, item.quantity + step));
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circularIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color? iconColor,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Icon(icon, size: 20, color: iconColor ?? Colors.grey[700]),
      ),
    );
  }
}

/// Smart Weight / Money Amount dialog for loose/weighted items (e.g., 0.5 kg flour or 5 DH of flour)
class _WeightAmountDialog extends StatefulWidget {
  final Product product;
  final double? initialKg;

  const _WeightAmountDialog({required this.product, this.initialKg});

  @override
  State<_WeightAmountDialog> createState() => _WeightAmountDialogState();
}

class _WeightAmountDialogState extends State<_WeightAmountDialog> {
  final _weightController = TextEditingController();
  final _moneyController = TextEditingController();
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    final initWeight = widget.initialKg ?? 0.5;
    _setWeight(initWeight);
  }

  @override
  void dispose() {
    _weightController.dispose();
    _moneyController.dispose();
    super.dispose();
  }

  void _setWeight(double kg) {
    _isSyncing = true;
    _weightController.text =
        kg.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    final money = kg * widget.product.price;
    _moneyController.text = money.toStringAsFixed(2);
    _isSyncing = false;
    setState(() {});
  }

  void _setMoney(double dh) {
    if (widget.product.price <= 0) return;
    _isSyncing = true;
    _moneyController.text = dh.toStringAsFixed(2);
    final kg = dh / widget.product.price;
    _weightController.text =
        kg.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    _isSyncing = false;
    setState(() {});
  }

  void _onWeightChanged(String value) {
    if (_isSyncing) return;
    final kg = AppValidators.parsePrice(value);
    if (kg != null && kg >= 0) {
      _isSyncing = true;
      _moneyController.text = (kg * widget.product.price).toStringAsFixed(2);
      _isSyncing = false;
      setState(() {});
    }
  }

  void _onMoneyChanged(String value) {
    if (_isSyncing || widget.product.price <= 0) return;
    final dh = AppValidators.parsePrice(value);
    if (dh != null && dh >= 0) {
      _isSyncing = true;
      final kg = dh / widget.product.price;
      _weightController.text =
          kg.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
      _isSyncing = false;
      setState(() {});
    }
  }

  void _submit() {
    final kg = AppValidators.parsePrice(_weightController.text);
    if (kg != null && kg > 0) {
      Navigator.pop(context, kg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.scale_outlined, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.product.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${widget.product.price.toStringAsFixed(2)} ${context.tr('currency')} / ${context.tr('unitKg')}',
                  style: TextStyle(fontSize: 12, color: primaryColor),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('weightOrMoneyHint'),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: _onWeightChanged,
                    decoration: InputDecoration(
                      labelText: context.tr('weightLabel'),
                      suffixText: context.tr('unitKg'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _moneyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: _onMoneyChanged,
                    decoration: InputDecoration(
                      labelText: context.tr('byAmountLabel'),
                      suffixText: context.tr('currency'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('quickWeights'),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _quickPill('250g', () => _setWeight(0.25), primaryColor),
                _quickPill('500g', () => _setWeight(0.5), primaryColor),
                _quickPill('1 kg', () => _setWeight(1.0), primaryColor),
                _quickPill('2 kg', () => _setWeight(2.0), primaryColor),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              context.tr('quickAmounts'),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _quickPill('2 DH', () => _setMoney(2), const Color(0xFFEA580C)),
                _quickPill('5 DH', () => _setMoney(5), const Color(0xFFEA580C)),
                _quickPill(
                    '10 DH', () => _setMoney(10), const Color(0xFFEA580C)),
                _quickPill(
                    '20 DH', () => _setMoney(20), const Color(0xFFEA580C)),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.add_shopping_cart, size: 18),
          label: Text(context.tr('addToCart')),
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _quickPill(String text, VoidCallback onTap, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Quick free-amount dialog for unregistered/ad-hoc sales
class _QuickAmountDialog extends StatefulWidget {
  const _QuickAmountDialog();

  @override
  State<_QuickAmountDialog> createState() => _QuickAmountDialogState();
}

class _QuickAmountDialogState extends State<_QuickAmountDialog> {
  final _amountController = TextEditingController();
  final _labelController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _amountController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final amount = AppValidators.parsePrice(_amountController.text)!;
      final label = _labelController.text.trim().isEmpty
          ? context.tr('quickSaleDefaultLabel')
          : _labelController.text.trim();
      Navigator.pop(context, (label: label, amount: amount));
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFEA580C);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('quickSale'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _amountController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('quickSaleAmount'),
                hintText: '0.00',
                prefixText: '${context.tr('currency')} ',
              ),
              validator: AppValidators.price(
                requiredMessage: context.tr('priceRequired'),
                invalidMessage: context.tr('priceInvalid'),
                negativeMessage: context.tr('priceNegative'),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _labelController,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.tr('quickSaleNoteLabel'),
                hintText: context.tr('quickSaleNoteHint'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.add_shopping_cart, size: 18),
          label: Text(context.tr('addToCart')),
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _ManualBarcodeDialog extends StatefulWidget {
  const _ManualBarcodeDialog();

  @override
  State<_ManualBarcodeDialog> createState() => _ManualBarcodeDialogState();
}

class _ManualBarcodeDialogState extends State<_ManualBarcodeDialog> {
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
          const SizedBox(width: 10),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('manualBarcodeSubtitle'),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextFormField(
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            context.tr('cancel'),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.add_shopping_cart, size: 18),
          label: Text(context.tr('addToCart')),
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _ProductSearchSheet extends StatefulWidget {
  final ValueChanged<Product> onProductSelected;

  const _ProductSearchSheet({required this.onProductSelected});

  @override
  State<_ProductSearchSheet> createState() => _ProductSearchSheetState();
}

class _ProductSearchSheetState extends State<_ProductSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<ProductBloc>().add(LoadProducts());
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.search, color: primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('searchProduct'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: context.tr('searchProductHint'),
                prefixIcon: Icon(Icons.search, color: primaryColor),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: BlocBuilder<ProductBloc, ProductState>(
              builder: (context, state) {
                if (state.status == ProductStatus.loading &&
                    state.products.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.products.isEmpty) {
                  return Center(
                    child: Text(
                      context.tr('noProducts'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                final filtered = state.products.where((p) {
                  if (_query.isEmpty) return true;
                  return p.name.toLowerCase().contains(_query) ||
                      p.barcode.toLowerCase().contains(_query);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        context.tr('noMatchSearch'),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: ListTile(
                        leading: product.imageUrl.isNotEmpty
                            ? ProductThumbnail(
                                productId: product.id,
                                imageUrl: product.imageUrl,
                                size: 44,
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        title: Text(
                          product.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                '${product.price.toStringAsFixed(2)} ${context.tr('currency')}${product.isWeighted ? '/${context.tr('unitKg')}' : ''}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                  fontSize: 13,
                                ),
                              ),
                              if (product.barcode.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    product.barcode,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                              _buildMiniStockBadge(context, product),
                            ],
                          ),
                        ),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: Icon(
                            product.isWeighted
                                ? Icons.scale_outlined
                                : Icons.add_shopping_cart,
                            size: 16,
                          ),
                          label: Text(
                            context.tr('addToCart'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => widget.onProductSelected(product),
                        ),
                        onTap: () => widget.onProductSelected(product),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStockBadge(BuildContext context, Product product) {
    if (product.stock <= 0) {
      return Text(
        context.tr('outOfStock'),
        style: const TextStyle(
          fontSize: 11,
          color: Colors.red,
          fontWeight: FontWeight.bold,
        ),
      );
    }
    final qtyText = product.isWeighted
        ? '${product.formatQuantity(product.stock)} ${context.tr('unitKg')}'
        : product.formatQuantity(product.stock);
    return Text(
      '${context.tr('inStock')}: $qtyText',
      style: const TextStyle(
        fontSize: 11,
        color: Colors.green,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
