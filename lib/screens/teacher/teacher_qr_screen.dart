import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/app_colors.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';

class TeacherQrScreen extends StatefulWidget {
  const TeacherQrScreen({super.key});

  @override
  State<TeacherQrScreen> createState() => _TeacherQrScreenState();
}

class _TeacherQrScreenState extends State<TeacherQrScreen> {
  final _subjectController = TextEditingController();
  String? _qrData;
  Timer? _timer;
  int _remainingSeconds = 120;
  bool _isExpired = false;
  String? _currentSessionId;

  @override
  void dispose() {
    _subjectController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _generateQr() {
    if (_subjectController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a subject name')),
      );
      return;
    }

    // Generate session ID
    final sessionId = 'SESS-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1000)}';
    
    final data = {
      'sessionId': sessionId,
      'subject': _subjectController.text.trim(),
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    setState(() {
      _qrData = jsonEncode(data);
      _currentSessionId = sessionId;
      _remainingSeconds = 120;
      _isExpired = false;
    });

    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        setState(() {
          _isExpired = true;
          _timer?.cancel();
        });
      }
    });
  }

  void _reset() {
    setState(() {
      _qrData = null;
      _isExpired = false;
      _remainingSeconds = 120;
      _timer?.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Generate QR Attendance'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            if (_qrData == null) ...[
              const SizedBox(height: 40),
              const Icon(Icons.qr_code_2_rounded, size: 80, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                'Start a New Session',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the subject name below to generate a time-limited QR code.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              CustomTextField(
                controller: _subjectController,
                label: 'Subject Name',
                icon: Icons.book_outlined,
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                text: 'Generate Attendance QR',
                onPressed: _generateQr,
              ),
            ] else ...[
              // QR Display State
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Text(
                        _subjectController.text,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Session ID: ${_currentSessionId ?? "N/A"}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          QrImageView(
                            data: _qrData!,
                            version: QrVersions.auto,
                            size: 240.0,
                            gapless: false,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppColors.primary,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: AppColors.primary,
                            ),
                          ),
                          if (_isExpired)
                            Container(
                              width: 240,
                              height: 240,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.timer_off_rounded, color: AppColors.error, size: 60),
                                  SizedBox(height: 12),
                                  Text(
                                    'QR EXPIRED',
                                    style: TextStyle(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (!_isExpired) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.timer_outlined, color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Expires in $_remainingSeconds seconds',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _remainingSeconds / 120,
                            minHeight: 10,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _remainingSeconds < 20 ? AppColors.error : AppColors.primary,
                            ),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        PrimaryButton(
                          text: 'Generate New QR',
                          onPressed: _reset,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 48),
              if (!_isExpired)
                TextButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
                  label: const Text('Reset', style: TextStyle(color: AppColors.textSecondary)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
