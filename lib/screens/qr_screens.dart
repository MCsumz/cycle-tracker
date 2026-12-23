import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../store.dart';
import '../sync/home_sync.dart';
import '../sync/qr_transfer.dart';
import '../ui.dart';
import 'sync_screen.dart';

/// Zeigt alle Daten als wechselnde QR-Codes.
class ShowQrScreen extends StatefulWidget {
  const ShowQrScreen({super.key, required this.store});
  final Store store;

  @override
  State<ShowQrScreen> createState() => _ShowQrScreenState();
}

class _ShowQrScreenState extends State<ShowQrScreen> {
  late final _codes = QrTransfer.encode(widget.store.doc);
  late final Timer _timer;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_codes.length > 1) setState(() => _i = (_i + 1) % _codes.length);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l.twoPhones)),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(child: QrCard(_codes[_i])),
              const SizedBox(height: 8),
              Text(context.l.qrPart(_i + 1, _codes.length),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(context.l.qrHint),
            ],
          ),
        ),
      );
}

/// Öffnet die Kamera und meldet, was dabei herauskam.
Future<void> scanQr(BuildContext context, Store store, HomeSync sync) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await Navigator.push<String>(
    context,
    MaterialPageRoute(builder: (_) => ScanScreen(store: store, sync: sync)),
  );
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Liest beide Arten von Codes: Daten und die Verbindung zum Heimserver.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.store,
    required this.sync,
    this.camera,
  });
  final Store store;
  final HomeSync sync;

  /// Ersatz für die Kamera in Tests.
  final Widget Function(void Function(String code) onCode)? camera;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _transfer = QrTransfer();
  late final _camera = MobileScannerController(
    // Die Codes wechseln schnell, jede Verzögerung kostet eine Runde.
    detectionSpeed: DetectionSpeed.unrestricted,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;
  bool _failed = false;

  @override
  void dispose() {
    if (widget.camera == null) unawaited(_camera.dispose());
    super.dispose();
  }

  Future<void> _onCode(String code) async {
    if (_done) return;
    final l = context.l;
    try {
      final String message;
      if (HomeSync.isPairingCode(code)) {
        _done = true;
        await widget.sync.pair(code);
        unawaited(widget.sync.sync());
        message = l.connected;
      } else {
        final before = _transfer.received;
        final doc = _transfer.add(code);
        if (doc == null) {
          if (_transfer.received != before) setState(() => _failed = false);
          return;
        }
        _done = true;
        message = await widget.store.mergeIn(doc) ? l.dataTaken : l.dataSame;
      }
      if (mounted) Navigator.pop(context, message);
    } on FormatException {
      _done = false;
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final n = _transfer.total;
    return Scaffold(
      appBar: AppBar(title: Text(l.scanQr)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          widget.camera?.call(_onCode) ??
              MobileScanner(
                controller: _camera,
                onDetect: (capture) {
                  for (final b in capture.barcodes) {
                    if (b.rawValue != null) unawaited(_onCode(b.rawValue!));
                  }
                },
                errorBuilder: (context, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Hint(l.cameraFailed,
                        icon: Icons.no_photography_outlined),
                  ),
                ),
              ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black87,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (n > 0) ...[
                        LinearProgressIndicator(value: _transfer.received / n),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        _failed
                            ? l.scanFailed
                            : n > 0
                                ? l.scanProgress(_transfer.received, n)
                                : l.scanHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
