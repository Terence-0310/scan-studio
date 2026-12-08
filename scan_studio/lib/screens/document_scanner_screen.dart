import 'dart:io';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/feature.dart';
import '../models/scan_record.dart';
import '../services/doc_processing.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'doc_crop_screen.dart';

/// Đề tài 5: Document Scanner (package `google_mlkit_document_scanner`).
class DocumentScannerScreen extends StatefulWidget {
  const DocumentScannerScreen({super.key});

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen> {
  final feature = features[4];

  /// true: Google ML Kit, false: trình quét tích hợp (offline).
  bool _useMlKit = true;
  ScannerMode _mode = ScannerMode.full;
  double _pageLimit = 5;
  bool _galleryImport = true;
  bool _busy = false;

  List<String> _pages = [];
  String? _pdfPath;
  int _pdfPages = 0;
  final _pageController = PageController(viewportFraction: .82);
  int _current = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _scan() => _useMlKit ? _scanMlKit() : _scanBuiltIn();

  // ---------------- Engine 1: Google ML Kit Document Scanner ----------------
  Future<void> _scanMlKit() async {
    setState(() => _busy = true);
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg, DocumentFormat.pdf},
        mode: _mode,
        pageLimit: _pageLimit.round(),
        isGalleryImport: _galleryImport,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      final images = result.images ?? [];
      if (!mounted) return;
      _setResult(images, result.pdf?.uri, result.pdf?.pageCount);
    } on PlatformException catch (e) {
      if (mounted) _offerBuiltIn(e.message ?? e.code);
    } catch (e) {
      if (mounted) _offerBuiltIn(e.toString());
    } finally {
      scanner.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  /// ML Kit Document Scanner cần Google Play Services tải module về máy.
  /// Trên emulator không có Play Store, module thường không tải được ->
  /// Google trả về "cancelled". Gợi ý chuyển sang trình quét tích hợp.
  void _offerBuiltIn(String error) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(
            error.toLowerCase().contains('cancel')
                ? 'Đã huỷ / Play Services chưa sẵn sàng'
                : 'ML Kit lỗi: $error',
          ),
          action: SnackBarAction(
            label: 'DÙNG TÍCH HỢP',
            onPressed: () {
              setState(() => _useMlKit = false);
              _scanBuiltIn();
            },
          ),
        ),
      );
  }

  // ---------------- Engine 2: Trình quét tích hợp (offline) ----------------
  Future<void> _scanBuiltIn() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        Widget option(String value, IconData icon, String title, String sub) =>
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                radius: Radii.md,
                padding: const EdgeInsets.all(14),
                onTap: () => Navigator.pop(context, value),
                child: Row(
                  children: [
                    GradientIcon(
                      icon: icon,
                      colors: feature.colors,
                      size: 44,
                      glow: false,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sub,
                            style: TextStyle(
                              color: context.p.textSoft,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.p.textMuted,
                    ),
                  ],
                ),
              ),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 14, left: 4),
                  child: Text(
                    'Chọn nguồn ảnh tài liệu',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                option(
                  'camera',
                  Icons.photo_camera_rounded,
                  'Chụp bằng camera',
                  'Đặt tài liệu trên mặt phẳng, đủ sáng',
                ),
                option(
                  'gallery',
                  Icons.photo_library_rounded,
                  'Chọn từ thư viện',
                  'Dùng ảnh tài liệu đã chụp sẵn',
                ),
                option(
                  'sample',
                  Icons.description_rounded,
                  'Dùng tài liệu mẫu',
                  'Ảnh trang giấy chụp nghiêng có sẵn trong app',
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return; // đóng bảng chọn = huỷ
    String? path;
    if (choice == 'sample') {
      final data = await rootBundle.load('assets/samples/document_sample.jpg');
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/document_sample.jpg');
      await f.writeAsBytes(data.buffer.asUint8List());
      path = f.path;
    } else {
      final x = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      );
      path = x?.path;
    }
    if (path == null || !mounted) return;

    final page = await Navigator.of(context).push<String>(
      fadeRoute(DocCropScreen(imagePath: path, colors: feature.colors)),
    );
    if (page == null || !mounted) return;

    setState(() => _busy = true);
    final pages = [..._pages, page];
    final dir = await getApplicationDocumentsDirectory();
    final pdf = await DocProcessing.buildPdf(
      pages,
      '${dir.path}/scan_studio_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _setResult(pages, pdf, pages.length, jumpToLast: true);
  }

  void _setResult(
    List<String> images,
    String? pdf,
    int? pdfPages, {
    bool jumpToLast = false,
  }) {
    setState(() {
      _pages = images;
      _pdfPath = pdf;
      _pdfPages = pdfPages ?? images.length;
      _current = jumpToLast ? images.length - 1 : 0;
    });
    if (_pageController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) _pageController.jumpToPage(_current);
      });
    }
    if (images.isNotEmpty) {
      HistoryService.instance.add(
        ScanRecord(
          value:
              'Tài liệu ${images.length} trang${pdf != null ? ' (PDF)' : ''}',
          format: 'DOCUMENT',
          source: feature.title,
          type: ContentType.text,
        ),
      );
    }
  }

  void _clear() => setState(() {
    _pages = [];
    _pdfPath = null;
    _current = 0;
  });

  Future<void> _saveCurrent() async {
    if (_pages.isEmpty) return;
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        await Gal.requestPermission(toAlbum: true);
      }
      await Gal.putImage(_pages[_current], album: 'Scan Studio');
      if (mounted) {
        showMessage(context, 'Đã lưu trang ${_current + 1} vào thư viện');
      }
    } on GalException catch (e) {
      if (mounted) showMessage(context, 'Lỗi lưu: ${e.type.message}');
    }
  }

  Future<void> _sharePdf() async {
    final p = _pdfPath;
    if (p == null) {
      await SharePlus.instance.share(
        ShareParams(files: _pages.map((e) => XFile(e)).toList()),
      );
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(p, mimeType: 'application/pdf')],
        text: 'Tài liệu quét bằng Scan Studio',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return FeatureScaffold(
      feature: feature,
      bottom: PrimaryButton(
        label: _busy
            ? 'Đang xử lý...'
            : (!_useMlKit && _pages.isNotEmpty
                  ? 'Thêm trang'
                  : 'Quét tài liệu'),
        icon: !_useMlKit && _pages.isNotEmpty
            ? Icons.add_rounded
            : Icons.document_scanner_rounded,
        colors: feature.colors,
        loading: _busy,
        onPressed: _scan,
      ),
      children: [
        FadeInUp(
          duration: const Duration(milliseconds: 450),
          from: 24,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('Engine xử lý'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.auto_awesome_rounded, size: 18),
                        label: Text('Google ML Kit'),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.offline_bolt_rounded, size: 18),
                        label: Text('Tích hợp'),
                      ),
                    ],
                    selected: {_useMlKit},
                    onSelectionChanged: (s) =>
                        setState(() => _useMlKit = s.first),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _useMlKit
                      ? 'Giao diện quét của Google — cần Google Play Services.'
                      : 'Chạy offline: tự dò viền, kéo 4 góc, nắn phối cảnh, bộ lọc, xuất PDF.',
                  style: TextStyle(
                    color: p.textSoft,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  child: !_useMlKit
                      ? const SizedBox(width: double.infinity)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Divider(height: 32, color: p.border),
                            const FieldLabel('Chế độ quét'),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<ScannerMode>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment(
                                    value: ScannerMode.base,
                                    label: Text('Cơ bản'),
                                  ),
                                  ButtonSegment(
                                    value: ScannerMode.filter,
                                    label: Text('Bộ lọc'),
                                  ),
                                  ButtonSegment(
                                    value: ScannerMode.full,
                                    label: Text('Đầy đủ'),
                                  ),
                                ],
                                selected: {_mode},
                                onSelectionChanged: (s) =>
                                    setState(() => _mode = s.first),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              switch (_mode) {
                                ScannerMode.base =>
                                  'Chụp + cắt viền, xoay, xoá trang',
                                ScannerMode.filter =>
                                  'Thêm bộ lọc màu (đen trắng, xám...)',
                                ScannerMode.full =>
                                  'Thêm xoá vết bẩn/ngón tay bằng AI (ML)',
                              },
                              style: TextStyle(color: p.textSoft, fontSize: 13),
                            ),
                            const SizedBox(height: 18),
                            FieldLabel(
                              'Số trang tối đa',
                              trailing: Tag(
                                '${_pageLimit.round()} trang',
                                color: feature.colors.last,
                              ),
                            ),
                            Slider(
                              value: _pageLimit,
                              min: 1,
                              max: 20,
                              divisions: 19,
                              activeColor: feature.colors.last,
                              onChanged: (v) => setState(() => _pageLimit = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Cho phép nhập từ thư viện'),
                              value: _galleryImport,
                              activeThumbColor: Colors.white,
                              activeTrackColor: feature.colors.last,
                              onChanged: (v) =>
                                  setState(() => _galleryImport = v),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
        if (_useMlKit) ...[
          const SizedBox(height: 14),
          const InfoNote(
            warning: true,
            text:
                'Emulator không có Play Store sẽ không tải được module ML Kit '
                'Document Scanner. Khi đó app sẽ gợi ý chuyển sang engine "Tích hợp".',
          ),
        ],
        const SizedBox(height: 20),
        if (_pages.isEmpty)
          FadeIn(
            delay: const Duration(milliseconds: 250),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: EmptyState(
                icon: Icons.description_outlined,
                color: feature.colors.last,
                title: 'Chưa có tài liệu nào',
                subtitle: 'Nhấn "Quét tài liệu" ở bên dưới để bắt đầu.',
              ),
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kết quả · ${_pages.length} trang',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_pdfPath != null)
                Tag('PDF · $_pdfPages trang', color: AppColors.danger),
              IconButton(
                tooltip: 'Xoá kết quả',
                onPressed: _clear,
                icon: Icon(Icons.delete_outline_rounded, color: p.textSoft),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 420,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _current = i),
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  double page = _current.toDouble();
                  if (_pageController.position.haveDimensions) {
                    page = _pageController.page ?? page;
                  }
                  final diff = (page - i).abs().clamp(0.0, 1.0);
                  return Transform.scale(
                    scale: 1 - diff * .12,
                    child: Opacity(opacity: 1 - diff * .4, child: child),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Radii.md),
                      border: Border.all(color: p.border),
                      boxShadow: [
                        BoxShadow(
                          color: p.shadow,
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.file(File(_pages[i]), fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _current ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _current ? feature.colors.last : p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Trang ${_current + 1}/${_pages.length}',
              style: TextStyle(color: p.textSoft, fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Lưu trang',
                  icon: Icons.download_rounded,
                  onPressed: _saveCurrent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SecondaryButton(
                  label: _pdfPath != null ? 'Chia sẻ PDF' : 'Chia sẻ ảnh',
                  icon: _pdfPath != null
                      ? Icons.picture_as_pdf_rounded
                      : Icons.share_rounded,
                  onPressed: _sharePdf,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
