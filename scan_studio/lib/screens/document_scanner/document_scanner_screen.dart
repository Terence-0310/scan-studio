import 'dart:io';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/document_repository.dart';
import 'package:scan_studio/screens/document_scanner/doc_crop_screen.dart';
import 'package:scan_studio/screens/documents/document_detail_screen.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/services/platform_service.dart';
import 'package:scan_studio/widgets/common.dart';

/// Một trang trong phiên quét hiện tại (chưa lưu).
class _SessionPage {
  _SessionPage(this.path, this.filter, this.engine);
  final String path;
  final String filter;
  final DocEngine engine;
}

/// Đề tài 5: Document Scanner.
///
/// Hai engine:
/// 1. Google ML Kit Document Scanner (package `google_mlkit_document_scanner`)
///    — giao diện quét của Google, cần Google Play Services.
/// 2. Engine tích hợp (offline) — tự dò viền, kéo 4 góc, nắn phối cảnh,
///    bộ lọc; viết bằng package `image`, chạy trong Isolate.
///
/// Mỗi lần quét thêm trang vào "phiên"; người dùng sắp xếp / xoá trang,
/// đặt tên rồi lưu → tài liệu nằm lâu dài trong tab "Tài liệu".
class DocumentScannerScreen extends StatefulWidget {
  const DocumentScannerScreen({super.key});

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen> {
  final feature = features[4];

  DocEngine _engine = DocEngine.googleMlKit;
  ScannerMode _mode = ScannerMode.full;
  double _pageLimit = 5;
  bool _galleryImport = true;
  bool _busy = false;
  PlayServicesStatus? _play;

  final List<_SessionPage> _pages = [];

  @override
  void initState() {
    super.initState();
    PlatformService.playServices().then((s) {
      if (!mounted) return;
      setState(() {
        _play = s;
        // Không có Play Store → mặc định dùng engine tích hợp.
        if (s.checked && !s.canDownloadModules) _engine = DocEngine.builtIn;
      });
    });
  }

  Future<void> _addPage() =>
      _engine == DocEngine.googleMlKit ? _scanMlKit() : _scanBuiltIn();

  // ---------------- Engine 1: Google ML Kit Document Scanner ----------------
  Future<void> _scanMlKit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        // Chỉ lấy ảnh JPEG: app tự dựng PDF A4 từ ảnh các trang khi lưu.
        documentFormats: {DocumentFormat.jpeg},
        mode: _mode,
        pageLimit: _pageLimit.round(),
        isGalleryImport: _galleryImport,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      final images = result.images ?? const [];
      if (!mounted) return;
      setState(
        () => _pages.addAll(
          images.map(
            (e) => _SessionPage(e, DocFilterX.mlKit, DocEngine.googleMlKit),
          ),
        ),
      );
      if (images.isNotEmpty) {
        showMessage(context, 'ML Kit trả về ${images.length} trang');
      }
    } on PlatformException catch (e) {
      if (mounted) _offerBuiltIn(e.message ?? e.code);
    } catch (e) {
      if (mounted) _offerBuiltIn(e.toString());
    } finally {
      await scanner.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  /// ML Kit Document Scanner cần Google Play Services tải module về máy.
  /// Không tải được (emulator không có Play Store) → Google trả về lỗi hoặc
  /// "cancelled". Gợi ý chuyển sang engine tích hợp — ghi rõ là engine khác.
  void _offerBuiltIn(String error) {
    final cancelled = error.toLowerCase().contains('cancel');
    showMessage(
      context,
      cancelled
          ? 'Đã huỷ, hoặc Google Play Services chưa sẵn sàng'
          : 'ML Kit Document Scanner lỗi: $error',
      action: SnackBarAction(
        label: 'DÙNG ENGINE TÍCH HỢP',
        onPressed: () {
          setState(() => _engine = DocEngine.builtIn);
          _scanBuiltIn();
        },
      ),
    );
  }

  // ---------------- Engine 2: Engine tích hợp (offline) ----------------
  Future<void> _scanBuiltIn() async {
    if (_busy) return;
    final choice = await _pickSource();
    if (!mounted || choice == null) return;
    String? path;
    try {
      if (choice == 'sample') {
        final data = await rootBundle.load(
          'assets/samples/document_sample.jpg',
        );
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
    } on PlatformException catch (e) {
      if (mounted) showMessage(context, describeError(e));
      return;
    }
    if (path == null || !mounted) return;

    final page = await Navigator.of(context).push<CropResult>(
      fadeRoute(DocCropScreen(imagePath: path, colors: feature.colors)),
    );
    if (page == null || !mounted) return;
    setState(
      () => _pages.add(
        _SessionPage(page.path, page.filter.name, DocEngine.builtIn),
      ),
    );
  }

  Future<String?> _pickSource() => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      Widget option(String value, IconData icon, String title, String sub) =>
          ListTile(
            leading: GradientIcon(
              icon: icon,
              colors: feature.colors,
              size: 40,
              glow: false,
            ),
            title: Text(title),
            subtitle: Text(sub),
            onTap: () => Navigator.pop(context, value),
          );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
              'Tài liệu mẫu',
              'Ảnh trang giấy chụp nghiêng có sẵn trong app',
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );

  /// Ảnh trang trong phiên là bản sao TẠM do app tạo (ảnh sau khi cắt hoặc
  /// ảnh ML Kit trả về), không phải ảnh gốc của người dùng → xoá khi không
  /// còn dùng để không để lại file rác.
  Future<void> _deleteTempFiles(Iterable<String> paths) async {
    for (final path in paths) {
      try {
        await File(path).delete();
      } on FileSystemException {
        // file đã bị hệ thống dọn
      }
    }
  }

  void _removePage(int i) {
    final removed = _pages[i];
    setState(() => _pages.removeAt(i));
    _deleteTempFiles([removed.path]);
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;
      _pages.insert(newIndex, _pages.removeAt(oldIndex));
    });
  }

  Future<void> _rotatePage(int i) async {
    if (_busy) return;
    final page = _pages[i];
    setState(() => _busy = true);
    try {
      final bytes = await DocProcessing.rotate(
        await File(page.path).readAsBytes(),
      );
      final dir = await getTemporaryDirectory();
      final f = File(
        '${dir.path}/rot_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await f.writeAsBytes(bytes);
      if (mounted) {
        setState(
          () => _pages[i] = _SessionPage(f.path, page.filter, page.engine),
        );
      }
      await _deleteTempFiles([page.path]);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Đặt tên → lưu bằng DocumentsController → mở chi tiết tài liệu.
  Future<void> _save() async {
    if (_pages.isEmpty || _busy) return;
    final now = DateTime.now();
    final name = await promptText(
      context,
      title: 'Đặt tên tài liệu',
      initial: 'Tài liệu ${Fmt.shortDateTime(now)}',
    );
    if (name == null || !mounted) return;
    setState(() => _busy = true);
    try {
      // Engine của tài liệu: nếu có trang nào từ ML Kit thì ghi ML Kit.
      final engine = _pages.any((e) => e.engine == DocEngine.googleMlKit)
          ? DocEngine.googleMlKit
          : DocEngine.builtIn;
      final doc = await AppServices.instance.documents.create(
        title: name,
        engine: engine,
        drafts: [for (final pg in _pages) PageDraft(pg.path, pg.filter)],
      );
      await AppServices.instance.history.add(
        ScanRecord(
          value: '${doc.title} (${doc.pageCount} trang, PDF)',
          format: ScanRecord.documentFormat,
          source: ScanSource.document,
          type: ContentType.text,
        ),
      );
      // Repository đã chép ảnh sang thư mục riêng của tài liệu.
      await _deleteTempFiles(_pages.map((e) => e.path).toList());
      if (!mounted) return;
      setState(_pages.clear);
      showMessage(context, 'Đã lưu "${doc.title}" vào tab Tài liệu');
      Navigator.of(context)
          .push(fadeRoute(DocumentDetailScreen(documentId: doc.id!)));
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmDiscard() => confirmAction(
    context,
    title: 'Bỏ ${_pages.length} trang chưa lưu?',
    message: 'Các trang vừa quét sẽ bị mất nếu bạn thoát mà không lưu.',
    confirmLabel: 'Bỏ trang',
    icon: Icons.warning_amber_rounded,
    destructive: true,
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _pages.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          _deleteTempFiles(_pages.map((e) => e.path).toList());
          setState(_pages.clear);
          Navigator.of(context).pop();
        }
      },
      child: FeatureScaffold(
        feature: feature,
        bottom: Row(
          children: [
            if (_pages.isNotEmpty) ...[
              Expanded(
                child: SecondaryButton(
                  label: 'Thêm trang',
                  icon: Icons.add_a_photo_rounded,
                  onPressed: _busy ? null : _addPage,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: _pages.isEmpty
                    ? 'Quét tài liệu'
                    : 'Lưu tài liệu (${_pages.length})',
                icon: _pages.isEmpty
                    ? Icons.document_scanner_rounded
                    : Icons.save_rounded,
                colors: feature.colors,
                loading: _busy,
                onPressed: _pages.isEmpty ? _addPage : _save,
              ),
            ),
          ],
        ),
        children: [
          FadeInUp(
            duration: const Duration(milliseconds: 400),
            from: 20,
            child: _engineCard(),
          ),
          const SizedBox(height: 20),
          if (_pages.isEmpty)
            AppCard(
              padding: EdgeInsets.zero,
              child: EmptyState(
                icon: Icons.description_outlined,
                color: feature.colors.last,
                title: 'Chưa có trang nào',
                subtitle:
                    'Bấm "Quét tài liệu" để thêm trang đầu tiên.\n'
                    'Tài liệu đã lưu nằm ở tab "Tài liệu".',
              ),
            )
          else
            ..._sessionList(),
        ],
      ),
    );
  }

  Widget _engineCard() {
    final p = context.p;
    final play = _play;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Engine xử lý'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<DocEngine>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: DocEngine.googleMlKit,
                  icon: Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text('Google ML Kit'),
                ),
                ButtonSegment(
                  value: DocEngine.builtIn,
                  icon: Icon(Icons.offline_bolt_rounded, size: 18),
                  label: Text('Tích hợp'),
                ),
              ],
              selected: {_engine},
              onSelectionChanged: (s) => setState(() => _engine = s.first),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _engine == DocEngine.googleMlKit
                ? 'Giao diện quét của Google: tự dò viền, cắt, lọc. '
                      'Cần Google Play Services + Play Store để tải module.'
                : 'Chạy offline trong app: tự dò viền (ngưỡng Otsu), kéo 4 góc, '
                      'nắn phối cảnh, 4 bộ lọc.',
            style: TextStyle(color: p.textSoft, fontSize: 13, height: 1.4),
          ),
          if (_engine == DocEngine.googleMlKit &&
              play != null &&
              play.checked &&
              !play.canDownloadModules) ...[
            const SizedBox(height: 12),
            InfoNote(
              warning: true,
              text:
                  'Thiết bị này ${play.hasPlayStore ? '' : 'không có Google Play Store, '}'
                  '${play.servicesAvailable ? '' : 'Google Play Services chưa sẵn sàng, '}'
                  'nên ML Kit Document Scanner nhiều khả năng không tải được '
                  'module. Hãy dùng engine "Tích hợp" hoặc điện thoại thật.',
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: _engine != DocEngine.googleMlKit
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Divider(height: 28, color: p.border),
                      const FieldLabel('Chế độ quét của ML Kit'),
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
                      const SizedBox(height: 14),
                      FieldLabel(
                        'Số trang tối đa mỗi lần quét',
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
                        onChanged: (v) => setState(() => _galleryImport = v),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _sessionList() {
    final p = context.p;
    return [
      Text(
        'Phiên quét · ${_pages.length} trang',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(
        'Kéo ≡ để đổi thứ tự. Trang được lưu khi bấm "Lưu tài liệu".',
        style: TextStyle(color: p.textMuted, fontSize: 12.5),
      ),
      const SizedBox(height: 12),
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: _pages.length,
        onReorder: _reorder,
        itemBuilder: (context, i) {
          final pg = _pages[i];
          return Padding(
            key: ObjectKey(pg),
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              radius: Radii.md,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(pg.path),
                      width: 54,
                      height: 70,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                      errorBuilder: (_, _, _) => Container(
                        width: 54,
                        height: 70,
                        color: p.surfaceAlt,
                        child: const Icon(Icons.broken_image_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trang ${i + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          pg.engine.label,
                          style: TextStyle(color: p.textSoft, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xoay 90°',
                    onPressed: _busy ? null : () => _rotatePage(i),
                    icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
                  ),
                  IconButton(
                    tooltip: 'Xoá trang',
                    onPressed: _busy ? null : () => _removePage(i),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle_rounded),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ];
  }
}
