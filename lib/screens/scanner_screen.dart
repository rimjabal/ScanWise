import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../widgets/effects/scanner_overlay.dart';
import '../widgets/manual_barcode_dialog.dart';

/// Full-screen camera that reads food / cosmetic barcodes (mobile_scanner).
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    // Product barcodes only (faster than looking for every format).
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );

  Rect? _target; // where the barcode is on screen
  bool _locked = false; // true once a barcode is detected
  Size _viewSize = Size.zero;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_locked || capture.barcodes.isEmpty) return;
    final barcode = capture.barcodes.first;
    final code = barcode.rawValue;
    if (code == null) return;

    // Haptic feedback: the phone "clicks" when the barcode is found.
    HapticFeedback.mediumImpact();
    setState(() {
      _locked = true;
      _target = _barcodeRectOnScreen(barcode.corners, capture.size);
    });

    // Let the user see the brackets snap, then open the product.
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.product,
        arguments: code,
      );
    });
  }

  /// Converts the barcode corners (in camera image pixels) to screen pixels.
  ///
  /// The camera preview uses BoxFit.cover: the image is scaled by
  /// `scale = max(screenW / imageW, screenH / imageH)` and centered,
  /// so the parts that overflow are cut. We apply the same math to the corners.
  Rect? _barcodeRectOnScreen(List<Offset> corners, Size imageSize) {
    if (corners.isEmpty || imageSize.isEmpty || _viewSize.isEmpty) return null;
    final scale = math.max(
      _viewSize.width / imageSize.width,
      _viewSize.height / imageSize.height,
    );
    final dx = (_viewSize.width - imageSize.width * scale) / 2;
    final dy = (_viewSize.height - imageSize.height * scale) / 2;

    final points = corners.map(
      (p) => Offset(p.dx * scale + dx, p.dy * scale + dy),
    );
    final xs = points.map((p) => p.dx);
    final ys = points.map((p) => p.dy);
    return Rect.fromLTRB(
      xs.reduce(math.min),
      ys.reduce(math.min),
      xs.reduce(math.max),
      ys.reduce(math.max),
    ).inflate(12); // a little margin around the bars
  }

  Future<void> _manualEntry() async {
    final code = await showManualBarcodeDialog(context);
    if (code == null || !mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.product, arguments: code);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          _viewSize = constraints.biggest;
          return Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                // Camera refused or missing: explain + offer manual entry.
                errorBuilder: (context, error) => _CameraError(
                  message: t.cameraError,
                  onManual: _manualEntry,
                ),
              ),
              ScannerOverlay(target: _target, locked: _locked),
              _TopBar(controller: _controller),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _locked ? t.barcodeFound : t.scanHint,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _manualEntry,
                          icon: const Icon(Icons.keyboard_outlined),
                          label: Text(t.enterBarcode),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                          ),
                        ),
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
}

/// Back button + flashlight toggle.
class _TopBar extends StatelessWidget {
  final MobileScannerController controller;
  const _TopBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            IconButton(
              color: Colors.white,
              icon: const BackButtonIcon(),
              onPressed: () => Navigator.pop(context),
            ),
            const Spacer(),
            IconButton(
              color: Colors.white,
              icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: controller.toggleTorch,
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  final String message;
  final VoidCallback onManual;
  const _CameraError({required this.message, required this.onManual});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white,
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
