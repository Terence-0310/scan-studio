import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/screens/result/result_screen.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/widgets/common.dart';
import 'package:scan_studio/widgets/scan_frame.dart';

/// Chuẩn hoá tên định dạng: qrCode → QR_CODE, ean13 → EAN_13.
String mobileFormatName(BarcodeFormat f) => f.name
    .replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z0-9])'), (_) => '_')
    .toUpperCase();

/// Bộ lọc chống trùng cho chế độ quét liên tục: cùng một mã xuất hiện lại
/// trong [window] thì bỏ qua (camera bắt cùng mã nhiều lần mỗi giây).
class DuplicateFilter {
  DuplicateFilter({this.window = const Duration(seconds: 3)});

  final Duration window;
  final Map<String, DateTime> _seen = {};

  /// true nếu [value] là mới (nên xử lý), false nếu là trùng.
  bool accept(String value, [DateTime? now]) {
    final t = now ?? DateTime.now();
    _seen.removeWhere((_, time) => t.difference(time) > window);
    if (_seen.containsKey(value)) return false;
    _seen[value] = t;
    return true;
  }

  void reset() => _seen.clear();
}

/// Đề tài 3: Mobile Scanner (package `mobile_scanner`).
/// Đây cũng là công cụ của nút "Quét nhanh" ở Trang chủ.
class MobileScannerScreen extends StatefulWidget {
  const MobileScannerScreen({super.key});

  @override
  State<MobileScannerScreen> createState() => _MobileScannerScreenState();
}

class _MobileScannerScreenState extends State<MobileScannerScreen> {
  final feature = features[2];

  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [BarcodeFormat.all],
  );

  /// Chế độ quét liên tục (không rời màn hình khi nhận được mã).
  bool _continuous = false;

  /// Đang xử lý 1 kết quả → bỏ qua các callback onDetect tiếp theo.
  bool _handling = false;

  /// Đang mở trang kết quả → camera dừng, KHÔNG tự bật lại khi app
  /// quay về từ nền (xem tham số useAppLifecycleState).
  bool _paused = false;
  bool _success = false;
  String? _lastFormat;
  double _zoom = 0;

  final _dup = DuplicateFilter();
  final List<ScanRecord> _session = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// onDetect có thể được gọi nhiều lần mỗi giây → lọc ở đây.
  void _onDetect(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty || _paused) return;
    if (_continuous) {
      for (final b in capture.barcodes) {
        _handleContinuous(b);
      }
    } else {
      _handleSingle(capture.barcodes.first);
    }
  }

  Future<ScanRecord?> _save(Barcode b) async {
    final value = b.rawValue ?? b.displayValue;
    if (value == null || value.trim().isEmpty) return null;
    return AppServices.instance.history.add(
      ScanRecord(
        value: value,
        format: mobileFormatName(b.format),
        source: ScanSource.mobile,
      ),
    );
  }

  /// Chế độ 1 lần: dừng camera → mở trang kết quả → quay lại thì quét tiếp.
  Future<void> _handleSingle(Barcode barcode) async {
    if (_handling) return;
    _handling = true;
    try {
      final record = await _save(barcode);
      if (record == null || !mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _success = true;
        _paused = true;
        _lastFormat = record.format;
      });
      await _controller.stop();
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      await ResultScreen.open(context, record, colors: feature.colors);
      if (!mounted) return;
      setState(() {
        _success = false;
        _paused = false;
      });
      await _controller.start();
    } finally {
      _handling = false;
    }
  }

  /// Chế độ liên tục: lưu mã mới vào danh sách, rung nhẹ, tiếp tục quét.
  Future<void> _handleContinuous(Barcode b) async {
    final value = b.rawValue ?? b.displayValue;
    if (value == null || value.trim().isEmpty || !_dup.accept(value)) return;
    HapticFeedback.lightImpact();
    final record = await _save(b);
    if (record == null || !mounted) return;
    setState(() {
      _session.removeWhere((e) => e.id == record.id);
      _session.insert(0, record);
      _lastFormat = record.format;
      _success = true;
    });
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _success = false);
  }

  Future<void> _openFromSession(ScanRecord r) async {
    setState(() => _paused = true);
    await _controller.stop();
    if (!mounted) return;
    await ResultScreen.open(context, r, colors: feature.colors);
    if (!mounted) return;
    setState(() => _paused = false);
    await _controller.start();
  }

  /// Quét mã trong ảnh thư viện bằng controller.analyzeImage().
  /// Ảnh có nhiều mã → cho người dùng chọn mã muốn xem.
  Future<void> _scanFromGallery() async {
    if (_handling) return;
    final XFile? image;
    try {
      image = await ImagePicker().pickImage(source: ImageSource.gallery);
    } on PlatformException catch (e) {
      if (mounted) showMessage(context, 'Không mở được thư viện: ${e.code}');
      return;
    }
    if (image == null || !mounted) return;
    try {
      final capture = await _controller.analyzeImage(image.path);
      if (!mounted) return;
      final codes = capture?.barcodes
          .where((b) => (b.rawValue ?? b.displayValue ?? '').isNotEmpty)
          .toList();
      if (codes == null || codes.isEmpty) {
        showMessage(context, 'Không tìm thấy mã nào trong ảnh');
        return;
      }
      final chosen = codes.length == 1 ? codes.first : await _choose(codes);
      if (chosen != null && mounted) await _handleSingle(chosen);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    }
  }

  Future<Barcode?> _choose(
    List<Barcode> codes,
  ) => showModalBottomSheet<Barcode>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Ảnh có ${codes.length} mã — chọn mã muốn xem',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (var i = 0; i < codes.length; i++)
                  ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    // preview: mã Wi-Fi chỉ hiện tên mạng, không lộ mật khẩu
                    title: Text(
                      ContentParser.preview(
                        codes[i].rawValue ?? codes[i].displayValue ?? '',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(mobileFormatName(codes[i].format)),
                    onTap: () => Navigator.pop(context, codes[i]),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final side = (size.shortestSide * .72).clamp(180.0, 360.0);
    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 70),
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
              // Khi đang xem kết quả thì không tự bật camera lúc app resume.
              useAppLifecycleState: !_paused,
              onDetect: _onDetect,
              errorBuilder: (context, error) => _ScannerError(error: error),
            ),
            ScanFrameOverlay(
              scanRect: scanRect,
              color: feature.colors.first,
              success: _success,
            ),
            // Chọn chế độ
            Positioned(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
              left: 0,
              right: 0,
              child: Center(
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected)
                          ? feature.colors.last
                          : Colors.black54,
                    ),
                    foregroundColor: const WidgetStatePropertyAll(Colors.white),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.filter_1_rounded, size: 18),
                      label: Text('Một lần'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.all_inclusive_rounded, size: 18),
                      label: Text('Liên tục'),
                    ),
                  ],
                  selected: {_continuous},
                  onSelectionChanged: (s) => setState(() {
                    _continuous = s.first;
                    _dup.reset();
                  }),
                ),
              ),
            ),
            // Gợi ý / trạng thái
            Positioned(
              top: scanRect.bottom + 20,
              left: 24,
              right: 24,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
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
                  child: Text(
                    _success
                        ? 'Đã nhận diện · ${_lastFormat ?? ''}'
                        : (_continuous
                              ? 'Quét liên tục · đưa lần lượt từng mã vào khung'
                              : 'Đưa mã QR / mã vạch vào giữa khung'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            // Điều khiển + kết quả phiên liên tục
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_continuous && _session.isNotEmpty) _sessionPanel(),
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
                  const SizedBox(height: 14),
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
                            onTap: unavailable ? null : _controller.toggleTorch,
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
          ],
        ),
      ),
    );
  }

  Widget _sessionPanel() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đã quét ${_session.length} mã (đã lưu vào lịch sử)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _session.clear();
                  _dup.reset();
                }),
                child: const Text('Xoá danh sách'),
              ),
            ],
          ),
          for (final r in _session.take(3))
            InkWell(
              onTap: () => _openFromSession(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(r.icon, color: Colors.white70, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    Text(
                      r.format,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
        ],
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
                semanticLabel: label,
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
        'Ứng dụng chưa được cấp quyền Camera.\n'
            'Vào Cài đặt > Ứng dụng > Scan Studio > Quyền để cấp quyền.\n'
            'Bạn vẫn có thể quét mã từ ảnh thư viện.',
      MobileScannerErrorCode.unsupported => 'Thiết bị không hỗ trợ quét mã.',
      _ =>
        'Lỗi khởi động camera:\n'
            '${error.errorDetails?.message ?? error.errorCode.name}',
    };
    return ColoredBox(
      color: Colors.black,
      child: ErrorState(message: msg, icon: Icons.no_photography_rounded),
    );
  }
}
