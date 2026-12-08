import 'dart:io';
import 'dart:ui' as ui;

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/constants/samples.dart';
import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/widgets/common.dart';
import 'package:scan_studio/screens/result/result_screen.dart';

/// Đề tài 4: Google's ML Kit Barcode Scanning
/// (package `google_mlkit_barcode_scanning`).
///
/// Chọn/chụp ảnh -> ML Kit nhận diện TẤT CẢ mã trong ảnh -> vẽ khung bao
/// (boundingBox) + hiển thị dữ liệu đã được phân loại (URL, Wi-Fi, vCard...).
class MlKitScannerScreen extends StatefulWidget {
  const MlKitScannerScreen({super.key});

  @override
  State<MlKitScannerScreen> createState() => _MlKitScannerScreenState();
}

class _MlKitScannerScreenState extends State<MlKitScannerScreen> {
  final feature = features[3];
  final _scanner = BarcodeScanner(formats: [BarcodeFormat.all]);

  File? _image;
  Size? _imageSize;
  List<Barcode> _barcodes = [];

  /// Bản ghi đã lưu vào lịch sử tương ứng từng mã (cùng thứ tự _barcodes).
  List<ScanRecord?> _saved = [];
  bool _busy = false;
  Duration? _elapsed;
  int? _selected;

  @override
  void dispose() {
    _scanner.close();
    // Ảnh chuẩn hoá là file tạm của màn hình này → xoá khi rời màn hình.
    _image?.delete().ignore();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    try {
      final x = await ImagePicker().pickImage(source: source);
      if (x != null) await _process(File(x.path));
    } on PlatformException catch (e) {
      if (mounted) showMessage(context, 'Không mở được ảnh: ${e.code}');
    }
  }

  Future<void> _useSample(String asset) async {
    if (_busy) return;
    try {
      final data = await rootBundle.load(asset);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${asset.split('/').last}');
      await file.writeAsBytes(data.buffer.asUint8List());
      await _process(file);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    }
  }

  /// Quy trình nhận diện:
  /// 1. Chuẩn hoá ảnh (xoay theo EXIF, thu nhỏ ≤ 2000 px) trong Isolate.
  /// 2. Bấm giờ bằng Stopwatch, gọi `processImage()` của ML Kit.
  /// 3. Lưu từng mã vào lịch sử, vẽ khung bao lên ảnh.
  Future<void> _process(File file) async {
    setState(() {
      _busy = true;
      _barcodes = [];
      _saved = [];
      _selected = null;
      _elapsed = null;
    });
    try {
      final dir = await getTemporaryDirectory();
      final (path, w, h) = await DocProcessing.normalize(
        file.path,
        '${dir.path}/mlkit_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      if (!mounted) return;
      final previous = _image;
      setState(() {
        _image = File(path);
        _imageSize = Size(w.toDouble(), h.toDouble());
      });
      // Ảnh chuẩn hoá trước đó là file tạm do app tạo → xoá cho gọn.
      if (previous != null && await previous.exists()) await previous.delete();

      final sw = Stopwatch()..start();
      final result = await _scanner.processImage(InputImage.fromFilePath(path));
      sw.stop();

      final saved = <ScanRecord?>[];
      for (final b in result) {
        final v = b.rawValue ?? b.displayValue;
        saved.add(
          v == null || v.isEmpty
              ? null
              : await AppServices.instance.history.add(
                  ScanRecord(
                    value: v,
                    format: _formatName(b.format),
                    source: ScanSource.mlkit,
                  ),
                ),
        );
      }
      if (!mounted) return;
      setState(() {
        _barcodes = result;
        _saved = saved;
        _elapsed = sw.elapsed;
        _busy = false;
      });
      if (result.isEmpty) {
        showMessage(context, 'ML Kit không tìm thấy mã nào trong ảnh');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, describeError(e));
    }
  }

  String _formatName(BarcodeFormat f) => switch (f) {
    BarcodeFormat.qrCode => 'QR_CODE',
    BarcodeFormat.ean13 => 'EAN_13',
    BarcodeFormat.ean8 => 'EAN_8',
    BarcodeFormat.code128 => 'CODE_128',
    BarcodeFormat.code39 => 'CODE_39',
    BarcodeFormat.code93 => 'CODE_93',
    BarcodeFormat.upca => 'UPC_A',
    BarcodeFormat.upce => 'UPC_E',
    BarcodeFormat.pdf417 => 'PDF417',
    BarcodeFormat.aztec => 'AZTEC',
    BarcodeFormat.dataMatrix => 'DATA_MATRIX',
    BarcodeFormat.itf => 'ITF',
    BarcodeFormat.codabar => 'CODABAR',
    _ => f.name.toUpperCase(),
  };

  String _typeName(BarcodeType t) => switch (t) {
    BarcodeType.url => 'URL',
    BarcodeType.wifi => 'Wi-Fi',
    BarcodeType.contactInfo => 'Danh bạ',
    BarcodeType.email => 'Email',
    BarcodeType.phone => 'Điện thoại',
    BarcodeType.sms => 'SMS',
    BarcodeType.product => 'Sản phẩm',
    BarcodeType.isbn => 'ISBN',
    BarcodeType.geoCoordinates => 'Toạ độ',
    BarcodeType.calendarEvent => 'Sự kiện',
    BarcodeType.driverLicense => 'Bằng lái',
    BarcodeType.text => 'Văn bản',
    BarcodeType.unknown => 'Không rõ',
  };

  /// Dữ liệu có cấu trúc mà ML Kit đã tách sẵn.
  List<MapEntry<String, String>> _details(Barcode b) {
    final v = b.value;
    final out = <MapEntry<String, String>>[];
    void add(String k, String? val) {
      if (val != null && val.isNotEmpty) out.add(MapEntry(k, val));
    }

    if (v is BarcodeUrl) {
      add('URL', v.url);
      add('Tiêu đề', v.title);
    } else if (v is BarcodeWifi) {
      add('SSID', v.ssid);
      // Không hiện mật khẩu trong danh sách: bấm mở Kết quả để xem.
      final pw = v.password ?? '';
      add('Mật khẩu', pw.isEmpty ? null : '•' * pw.length);
      add('Mã hoá', switch (v.encryptionType) {
        1 => 'Open',
        2 => 'WPA',
        3 => 'WEP',
        _ => null,
      });
    } else if (v is BarcodeContactInfo) {
      add(
        'Họ tên',
        v.formattedName ?? '${v.firstName ?? ''} ${v.lastName ?? ''}',
      );
      add('Tổ chức', v.organizationName);
      add('Điện thoại', v.phoneNumbers.map((e) => e.number).join(', '));
      add('Email', v.emails.map((e) => e.address).join(', '));
    } else if (v is BarcodeEmail) {
      add('Email', v.address);
      add('Tiêu đề', v.subject);
    } else if (v is BarcodePhone) {
      add('Số', v.number);
    } else if (v is BarcodeSMS) {
      add('Số', v.phoneNumber);
      add('Nội dung', v.message);
    } else if (v is BarcodeGeoPoint) {
      add('Vĩ độ', v.latitude?.toString());
      add('Kinh độ', v.longitude?.toString());
    }
    return out;
  }

  Color _colorFor(int i) => const [
    Color(0xFFD946EF),
    Color(0xFF06B6D4),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
  ][i % 5];

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return FeatureScaffold(
      feature: feature,
      bottom: Row(
        children: [
          Expanded(
            child: SecondaryButton(
              label: 'Chụp ảnh',
              icon: Icons.photo_camera_rounded,
              onPressed: _busy ? null : () => _pick(ImageSource.camera),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PrimaryButton(
              label: 'Thư viện',
              icon: Icons.photo_library_rounded,
              colors: feature.colors,
              loading: _busy,
              onPressed: () => _pick(ImageSource.gallery),
            ),
          ),
        ],
      ),
      children: [
        FadeInUp(
          duration: const Duration(milliseconds: 450),
          from: 24,
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('Thử nhanh với ảnh mẫu'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in Samples.barcodes)
                      ActionChip(
                        avatar: Icon(
                          Icons.image_outlined,
                          size: 18,
                          color: feature.colors.last,
                        ),
                        label: Text(s.label),
                        tooltip: s.description,
                        onPressed: _busy ? null : () => _useSample(s.asset),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Ảnh + khung bao
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _image == null
              ? AppCard(
                  key: const ValueKey('empty'),
                  padding: EdgeInsets.zero,
                  child: EmptyState(
                    icon: Icons.image_search_rounded,
                    color: feature.colors.last,
                    title: 'Chưa có ảnh',
                    subtitle:
                        'Chọn một ảnh có chứa mã QR / barcode.\n'
                        'ML Kit sẽ tìm TẤT CẢ các mã trong ảnh.',
                  ),
                )
              : Container(
                  key: ValueKey(_image!.path + _barcodes.length.toString()),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(Radii.lg),
                    border: Border.all(color: p.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Image.file(_image!, width: double.infinity),
                      if (_imageSize != null)
                        Positioned.fill(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutBack,
                            builder: (context, t, _) => CustomPaint(
                              painter: _BoxPainter(
                                barcodes: _barcodes,
                                imageSize: _imageSize!,
                                progress: t,
                                colorFor: _colorFor,
                                selected: _selected,
                              ),
                            ),
                          ),
                        ),
                      if (_busy)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black45,
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        if (_image != null && !_busy) ...[
          const SizedBox(height: 20),
          FadeIn(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _barcodes.isEmpty
                        ? 'Không tìm thấy mã nào'
                        : 'Tìm thấy ${_barcodes.length} mã',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_elapsed != null)
                  Tag(
                    '${_elapsed!.inMilliseconds} ms · on-device',
                    color: AppColors.success,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _barcodes.length; i++)
            FadeInUp(
              delay: Duration(milliseconds: 90 * i),
              duration: const Duration(milliseconds: 400),
              from: 20,
              child: _BarcodeCard(
                barcode: _barcodes[i],
                color: _colorFor(i),
                index: i + 1,
                format: _formatName(_barcodes[i].format),
                type: _typeName(_barcodes[i].type),
                details: _details(_barcodes[i]),
                selected: _selected == i,
                onTap: () =>
                    setState(() => _selected = _selected == i ? null : i),
                onOpen: i < _saved.length && _saved[i] != null
                    ? () => ResultScreen.open(
                        context,
                        _saved[i]!,
                        colors: feature.colors,
                      )
                    : null,
              ),
            ),
          if (_barcodes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Chạm vào thẻ để làm nổi khung tương ứng trên ảnh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textMuted, fontSize: 12.5),
              ),
            ),
        ],
      ],
    );
  }
}

class _BarcodeCard extends StatelessWidget {
  const _BarcodeCard({
    required this.barcode,
    required this.color,
    required this.index,
    required this.format,
    required this.type,
    required this.details,
    required this.selected,
    required this.onTap,
    required this.onOpen,
  });

  final Barcode barcode;
  final Color color;
  final int index;
  final String format;
  final String type;
  final List<MapEntry<String, String>> details;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '$index',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            format,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tag(type, color: color),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xem chi tiết',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.open_in_new_rounded,
                      size: 20,
                      color: p.textSoft,
                    ),
                    onPressed: onOpen,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  ContentParser.preview(barcode.rawValue ?? ''),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.4, fontSize: 14),
                ),
              ),
              if (details.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Column(
                    children: [
                      for (final d in details)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 90,
                                child: Text(
                                  d.key,
                                  style: TextStyle(
                                    color: p.textSoft,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  d.value,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Vẽ khung bao các mã ML Kit tìm thấy, scale từ toạ độ ảnh gốc sang widget.
class _BoxPainter extends CustomPainter {
  _BoxPainter({
    required this.barcodes,
    required this.imageSize,
    required this.progress,
    required this.colorFor,
    required this.selected,
  });

  final List<Barcode> barcodes;
  final Size imageSize;
  final double progress;
  final Color Function(int) colorFor;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / imageSize.width;
    final sy = size.height / imageSize.height;
    for (var i = 0; i < barcodes.length; i++) {
      final b = barcodes[i].boundingBox;
      final rect = Rect.fromLTRB(
        b.left * sx,
        b.top * sy,
        b.right * sx,
        b.bottom * sy,
      );
      final scaled = Rect.fromCenter(
        center: rect.center,
        width: rect.width * progress,
        height: rect.height * progress,
      );
      final color = colorFor(i);
      final isSel = selected == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(scaled.inflate(6), const Radius.circular(10)),
        Paint()..color = color.withValues(alpha: isSel ? .3 : .12),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(scaled.inflate(6), const Radius.circular(10)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 5 : 3,
      );
      // Nhãn số thứ tự
      final tp = TextPainter(
        text: TextSpan(
          text: ' ${i + 1} ',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final labelRect = Rect.fromLTWH(
        scaled.left - 6,
        scaled.top - 6 - tp.height - 4,
        tp.width + 8,
        tp.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(6)),
        Paint()..color = color,
      );
      tp.paint(canvas, labelRect.topLeft + const Offset(4, 2));
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.progress != progress ||
      old.barcodes != barcodes ||
      old.selected != selected;
}
