import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/app_colors.dart';
import '../../widgets/primary_button.dart';

class StudentQrScannerScreen extends StatefulWidget {
  const StudentQrScannerScreen({super.key});

  @override
  State<StudentQrScannerScreen> createState() => _StudentQrScannerScreenState();
}

class _StudentQrScannerScreenState extends State<StudentQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isScanned = false;
  String? _resultMessage;
  bool _isSuccess = false;
  Map<String, dynamic>? _sessionData;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleScan(BarcodeCapture capture) {
    if (_isScanned) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue != null) {
        setState(() {
          _isScanned = true;
        });
        _validateQR(rawValue);
        break;
      }
    }
  }

  void _validateQR(String rawData) {
    try {
      final Map<String, dynamic> data = jsonDecode(rawData);
      final int? timestamp = data['timestamp'];
      
      if (timestamp == null || data['sessionId'] == null || data['subject'] == null) {
        _showResult(false, 'Invalid QR format', null);
        return;
      }

      final int currentTime = DateTime.now().millisecondsSinceEpoch;
      final int diff = currentTime - timestamp;

      // 120,000 ms = 2 minutes
      if (diff <= 120000 && diff >= 0) {
        _showResult(true, 'Attendance Marked Successfully!', data);
      } else {
        _showResult(false, 'This QR code has expired.', data);
      }
    } catch (e) {
      _showResult(false, 'Failed to parse QR code.', null);
    }
  }

  void _showResult(bool success, String message, Map<String, dynamic>? data) {
    setState(() {
      _isSuccess = success;
      _resultMessage = message;
      _sessionData = data;
    });
  }

  void _scanAgain() {
    setState(() {
      _isScanned = false;
      _resultMessage = null;
      _isSuccess = false;
      _sessionData = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan QR Code', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            color: Colors.white,
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (context, state, child) {
                switch (state.torchState) {
                  case TorchState.off:
                    return const Icon(Icons.flash_off, color: Colors.grey);
                  case TorchState.on:
                    return const Icon(Icons.flash_on, color: Colors.yellow);
                  case TorchState.unavailable:
                    return const Icon(Icons.flash_off, color: Colors.red);
                  case TorchState.auto:
                    return const Icon(Icons.flash_auto, color: Colors.blue);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            color: Colors.white,
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (context, state, child) {
                return Icon(
                  state.cameraDirection == CameraFacing.front 
                      ? Icons.camera_front 
                      : Icons.camera_rear,
                );
              },
            ),
            iconSize: 32.0,
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Scanner
          MobileScanner(
            controller: _controller,
            onDetect: _handleScan,
          ),
          
          // Custom Overlay
          CustomPaint(
            painter: _ScannerOverlayPainter(),
            child: Container(),
          ),
          
          // Instructions
          if (!_isScanned)
            Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'Align QR code within the frame',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),

          // Result UI
          if (_isScanned && _resultMessage != null)
            _buildResultCard(),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 10,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _isSuccess ? AppColors.success.withValues(alpha: 0.1) : AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                      color: _isSuccess ? AppColors.success : AppColors.error,
                      size: 64,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _isSuccess ? 'Success!' : 'Scan Failed',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _isSuccess ? AppColors.success : AppColors.error,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _resultMessage!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (_sessionData != null) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    _buildInfoRow('Subject', _sessionData!['subject']),
                    const SizedBox(height: 8),
                    _buildInfoRow('Session ID', _sessionData!['sessionId']),
                  ],
                  const SizedBox(height: 32),
                  PrimaryButton(
                    text: 'Scan Again',
                    onPressed: _scanAgain,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textBody)),
      ],
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double cutoutWidth = size.width * 0.7;
    final double cutoutHeight = cutoutWidth;
    final double left = (size.width - cutoutWidth) / 2;
    final double top = (size.height - cutoutHeight) / 2;
    
    final cutoutRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, cutoutWidth, cutoutHeight),
      const Radius.circular(20),
    );

    // Background mask
    final maskPaint = Paint()..color = Colors.black.withValues(alpha: 0.6);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(cutoutRect),
      ),
      maskPaint,
    );

    // Border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawRRect(cutoutRect, borderPaint);
    
    // Glowing corners (Visual polish)
    final glowPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
      
    const double lineLen = 30.0;
    
    // Top Left
    canvas.drawLine(Offset(left, top), Offset(left + lineLen, top), glowPaint);
    canvas.drawLine(Offset(left, top), Offset(left, top + lineLen), glowPaint);
    
    // Top Right
    canvas.drawLine(Offset(left + cutoutWidth, top), Offset(left + cutoutWidth - lineLen, top), glowPaint);
    canvas.drawLine(Offset(left + cutoutWidth, top), Offset(left + cutoutWidth, top + lineLen), glowPaint);
    
    // Bottom Left
    canvas.drawLine(Offset(left, top + cutoutHeight), Offset(left + lineLen, top + cutoutHeight), glowPaint);
    canvas.drawLine(Offset(left, top + cutoutHeight), Offset(left, top + cutoutHeight - lineLen), glowPaint);
    
    // Bottom Right
    canvas.drawLine(Offset(left + cutoutWidth, top + cutoutHeight), Offset(left + cutoutWidth - lineLen, top + cutoutHeight), glowPaint);
    canvas.drawLine(Offset(left + cutoutWidth, top + cutoutHeight), Offset(left + cutoutWidth, top + cutoutHeight - lineLen), glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
