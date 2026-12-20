import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/receipt.dart';
import '../../data/repositories/receipt_repository.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  CameraController? _cam;
  bool _initializing = true;
  bool _processing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() { _error = 'No camera available'; _initializing = false; });
        return;
      }
      _cam = CameraController(cameras.first, ResolutionPreset.high, enableAudio: false);
      await _cam!.initialize();
      if (mounted) setState(() => _initializing = false);
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _initializing = false; });
    }
  }

  @override
  void dispose() {
    _cam?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_cam == null || _processing) return;
    setState(() => _processing = true);
    try {
      final xfile = await _cam!.takePicture();
      await _processImage(xfile.path);
    } catch (e) {
      if (mounted) setState(() => _processing = false);
      if (mounted) _showError('Capture failed: $e');
    }
  }

  Future<void> _processImage(String path) async {
    final recognizer = TextRecognizer();
    try {
      final inputImage = InputImage.fromFilePath(path);
      final recognized = await recognizer.processImage(inputImage);
      final text = recognized.text;

      final extracted = _extractReceiptData(text);
      await _saveAndNavigate(path, extracted);
    } finally {
      recognizer.close();
    }
  }

  String _detectCurrency(String text) {
    if (text.contains('€')) return 'EUR';
    if (text.contains('£')) return 'GBP';
    if (text.contains('¥') || text.contains('JPY') || text.contains('円')) return 'JPY';
    if (text.contains('₹') || text.contains('INR')) return 'INR';
    if (text.contains('R\$') || text.contains('BRL')) return 'BRL';
    if (text.contains('CAD') || text.contains('C\$')) return 'CAD';
    if (text.contains('AUD') || text.contains('A\$')) return 'AUD';
    return 'USD';
  }

  Map<String, dynamic> _extractReceiptData(String text) {
    double amount = 0.0;
    String merchant = 'Unknown Merchant';
    DateTime date = DateTime.now();
    final currency = _detectCurrency(text);

    // Try to extract total amount (look for TOTAL, AMOUNT DUE patterns)
    final amountRe = RegExp(r'(?:TOTAL|AMOUNT\s*DUE|GRAND\s*TOTAL|SUBTOTAL)[^\d]*(\d+[.,]\d{2})', caseSensitive: false);
    final amountMatch = amountRe.firstMatch(text);
    if (amountMatch != null) {
      amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '.')) ?? 0.0;
    } else {
      // Fallback: largest monetary amount
      final moneyRe = RegExp(r'[\$€£¥₹]?\s*(\d{1,4}[.,]\d{2})');
      double max = 0;
      for (final m in moneyRe.allMatches(text)) {
        final v = double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 0;
        if (v > max) max = v;
      }
      if (max > 0) amount = max;
    }

    // Merchant: first non-empty line
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    if (lines.isNotEmpty) merchant = lines.first.length > 40 ? lines.first.substring(0, 40) : lines.first;

    // Date: look for common date patterns
    final dateRe = RegExp(r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})');
    final dateMatch = dateRe.firstMatch(text);
    if (dateMatch != null) {
      try {
        final y = int.parse(dateMatch.group(3)!);
        final m = int.parse(dateMatch.group(2)!);
        final d = int.parse(dateMatch.group(1)!);
        date = DateTime(y < 100 ? 2000 + y : y, m, d);
      } catch (_) {}
    }

    return {'merchant': merchant, 'amount': amount, 'date': date, 'currency': currency};
  }

  Future<void> _saveAndNavigate(String imagePath, Map<String, dynamic> data) async {
    // Copy image to app documents
    final dir = await getApplicationDocumentsDirectory();
    final dest = '${dir.path}/receipts/${const Uuid().v4()}.jpg';
    await Directory('${dir.path}/receipts').create(recursive: true);
    await File(imagePath).copy(dest);

    final receipt = Receipt(
      id: const Uuid().v4(),
      merchant: data['merchant'] as String,
      amount: data['amount'] as double,
      currency: data['currency'] as String,
      date: data['date'] as DateTime,
      category: 'Other',
      imagePath: dest,
      createdAt: DateTime.now(),
    );

    final repo = ReceiptRepository();
    await repo.insert(receipt);

    if (mounted) {
      context.read<AppState>().recordScan();
      context.go('/receipt/${receipt.id}', extra: receipt);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan Receipt')),
        body: Center(child: Text(_error!, style: const TextStyle(color: AppColors.error))),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_cam!),
          // Viewfinder overlay
          CustomPaint(painter: _ViewfinderPainter()),
          // Top bar
          Positioned(
            top: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  IconButton(
                    icon: const Icon(LucideIcons.x, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                  const Spacer(),
                  Text('Point at a receipt', style: GoogleFonts.inter(color: Colors.white, fontSize: 16)),
                  const Spacer(),
                  const SizedBox(width: 48),
                ]),
              ),
            ),
          ),
          // Bottom capture button
          Positioned(
            bottom: 48, left: 0, right: 0,
            child: Center(
              child: _processing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : GestureDetector(
                      onTap: _capture,
                      child: Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(LucideIcons.camera, color: Colors.white, size: 32),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const margin = 40.0;
    const cornerLen = 24.0;
    final r = Rect.fromLTRB(margin, size.height * 0.25, size.width - margin, size.height * 0.75);

    // Draw corner marks
    final corners = <List<Offset>>[
      [r.topLeft, Offset(r.left + cornerLen, r.top), Offset(r.left, r.top + cornerLen)],
      [r.topRight, Offset(r.right - cornerLen, r.top), Offset(r.right, r.top + cornerLen)],
      [r.bottomLeft, Offset(r.left + cornerLen, r.bottom), Offset(r.left, r.bottom - cornerLen)],
      [r.bottomRight, Offset(r.right - cornerLen, r.bottom), Offset(r.right, r.bottom - cornerLen)],
    ];
    for (final corner in corners) {
      canvas.drawLine(corner[0], corner[1], paint);
      canvas.drawLine(corner[0], corner[2], paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
