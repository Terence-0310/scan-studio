import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/feature.dart';
import '../models/scan_record.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_frame.dart';
import 'result_screen.dart';

/// Đề tài 3: Mobile Scanner (package `mobile_scanner`).
class MobileScannerScreen extends StatefulWidget {
  const MobileScannerScreen({super.key});

  @override
  State<MobileScannerScreen> createState() => _MobileScannerScreenState();
}

class _MobileScannerScreenState extends State<MobileScannerScreen> {
  final feature = features[2];

  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.all],
  );

  bool _handling = false;
  bool _success = false;
  double _zoom = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatName(BarcodeFormat f) => f.name
      .replaceAllMapped(RegExp(r'(?<=[a-z0-9])([A-Z])'), (m) => '_${m[1]}')
      .toUpperCase();

  Future<void> _handle(Barcode barcode) async {
    final value = barcode.rawValue ?? barcode.displayValue;
    if (_handling || value == null || value.isEmpty) return;
    _handling = true;
    HapticFeedback.mediumImpact();
    setState(() => _success = true);
    await _controller.stop();

    final record = ScanRecord(
      value: value,
      format: _formatName(barcode.format),
      source: feature.title,
    );
    await HistoryService.instance.add(record);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await ResultScreen.open(context, record, colors: feature.colors);

    if (!mounted) return;
    setState(() => _success = false);
    _handling = false;
    await _controller.start();
  }

  Future<void> _scanFromGallery() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return;
    try {
      final capture = await _controller.analyzeImage(image.path);
      if (!mounted) return;
      if (capture == null || capture.barcodes.isEmpty) {
        showMessage(context, 'Không tìm thấy mã nào trong ảnh');
        return;
      }
      await _handle(capture.barcodes.first);
    } catch (e) {
      if (mounted) showMessage(context, 'Lỗi phân tích ảnh: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final side = size.width * .72;
    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 60),
      width: side,
      height: side,
    );

    // Màn hình camera luôn dùng theme Tối cho dễ nhìn trên nền hình ảnh.
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: Text('Đề tài ${feature.index} · ${feature.title}'),
          actions: [
            FeatureInfoButton(feature: feature),
            const SizedBox(width: 4),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              scanWindow: scanRect,
              tapToFocus: true,
              onDetect: (capture) {
                if (capture.barcodes.isNotEmpty) {
                  _handle(capture.barcodes.first);
                }
              },
              errorBuilder: (context, error) => _ScannerError(error: error),
            ),
            ScanFrameOverlay(
              scanRect: scanRect,
              color: feature.colors.first,
              success: _success,
            ),
            // Gợi ý
            Positioned(
              top: scanRect.bottom + 24,
              left: 24,
              right: 24,
              child: FadeInUp(
                from: 20,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _success
                          ? AppColors.success
                          : Colors.black.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _success
                              ? Icons.check_circle_rounded
                              : Icons.center_focus_strong_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _success
                              ? 'Đã nhận diện!'
                              : 'Đưa mã QR / mã vạch vào giữa khung',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Điều khiển
            Positioned(
              left: 20,
              right: 20,
              bottom: MediaQuery.paddingOf(context).bottom + 24,
              child: FadeInUp(
                delay: const Duration(milliseconds: 200),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.zoom_out_rounded, size: 20),
                          Expanded(
                            child: Slider(
                              value: _zoom,
                              activeColor: feature.colors.first,
                              onChanged: (v) {
                                setState(() => _zoom = v);
                                _controller.setZoomScale(v);
                              },
                            ),
                          ),
                          const Icon(Icons.zoom_in_rounded, size: 20),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _RoundButton(
                          icon: Icons.photo_library_rounded,
                          label: 'Thư viện',
                          onTap: _scanFromGallery,
                        ),
                        ValueListenableBuilder<MobileScannerState>(
                          valueListenable: _controller,
                          builder: (context, state, _) {
                            final on = state.torchState == TorchState.on;
                            final unavailable =
                                state.torchState == TorchState.unavailable;
                            return _RoundButton(
                              icon: on
                                  ? Icons.flashlight_on_rounded
                                  : Icons.flashlight_off_rounded,
                              label: unavailable ? 'Không có đèn' : 'Đèn',
                              active: on,
                              color: feature.colors.first,
                              onTap: unavailable
                                  ? null
                                  : _controller.toggleTorch,
                            );
                          },
                        ),
                        _RoundButton(
                          icon: Icons.cameraswitch_rounded,
                          label: 'Đổi camera',
                          onTap: () => _controller.switchCamera(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: active ? color : Colors.black.withValues(alpha: .55),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 60,
              height: 60,
              child: Icon(
                icon,
                color: onTap == null ? Colors.white38 : Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.error});
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final msg = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        'Ứng dụng chưa được cấp quyền Camera.\nVào Cài đặt để cấp quyền.',
      MobileScannerErrorCode.unsupported => 'Thiết bị không hỗ trợ quét mã.',
      _ =>
        'Lỗi khởi động camera:\n${error.errorDetails?.message ?? error.errorCode.name}',
    };
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_rounded,
                size: 72,
                color: Colors.white54,
              ),
              const SizedBox(height: 16),
              Text(msg, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
