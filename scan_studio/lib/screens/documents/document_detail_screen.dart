import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/widgets/common.dart';

/// Chi tiết 1 tài liệu: xem trước PDF, chia sẻ, đổi tên,
/// sắp xếp / xoá trang, xoá tài liệu.
class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key, required this.documentId});

  final int documentId;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  final _controller = AppServices.instance.documents;

  ScanDocument? _doc;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _controller.get(widget.documentId);
      if (!mounted) return;
      setState(() {
        _doc = d;
        _loading = false;
        _error = d == null ? 'Tài liệu không còn tồn tại' : null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = describeError(e);
        });
      }
    }
  }

  /// Chạy một thao tác có thể lâu (dựng lại PDF...) với vòng xoay chờ.
  /// Trả về false nếu thao tác lỗi (lỗi đã được báo cho người dùng).
  Future<bool> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
      return true;
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _pdfMissing => _doc != null && !File(_doc!.filePath).existsSync();

  Future<void> _rename() async {
    final d = _doc!;
    final name = await promptText(
      context,
      title: 'Đổi tên tài liệu',
      initial: d.title,
      hint: 'Ví dụ: Hợp đồng thuê nhà',
    );
    if (name == null || name.trim().isEmpty) return;
    await _run(() async {
      await _controller.rename(d.id!, name);
      await _load();
    });
  }

  Future<void> _share() async {
    final d = _doc!;
    if (_pdfMissing) {
      showMessage(context, 'File PDF bị thiếu — hãy bấm "Dựng lại PDF"');
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            d.filePath,
            mimeType: 'application/pdf',
            name: '${d.title}.pdf',
          ),
        ],
        subject: d.title,
      ),
    );
  }

  void _preview() {
    final d = _doc!;
    if (_pdfMissing) {
      showMessage(context, 'File PDF bị thiếu — hãy bấm "Dựng lại PDF"');
      return;
    }
    Navigator.of(context).push(fadeRoute(PdfPreviewScreen(doc: d)));
  }

  Future<void> _delete() async {
    final d = _doc!;
    final ok = await confirmAction(
      context,
      title: 'Xoá tài liệu?',
      message:
          '"${d.title}" (${d.pageCount} trang) và file PDF sẽ bị xoá '
          'vĩnh viễn khỏi máy.',
      confirmLabel: 'Xoá',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok) return;
    final deleted = await _run(() => _controller.delete(d.id!));
    if (deleted && mounted) {
      Navigator.of(context).pop();
      showMessage(context, 'Đã xoá tài liệu');
    }
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final d = _doc!;
    final pages = [...d.pages];
    if (newIndex > oldIndex) newIndex--;
    final moved = pages.removeAt(oldIndex);
    pages.insert(newIndex, moved);
    // Cập nhật giao diện ngay để thao tác kéo thả mượt, rồi lưu.
    setState(() => _doc = d.copyWith(pages: pages));
    final saved = await _run(() async {
      final updated = await _controller.reorder(
        d.id!,
        pages.map((e) => e.id!).toList(),
      );
      if (mounted) setState(() => _doc = updated);
    });
    // Lưu thất bại → hiển thị lại đúng thứ tự đang có trong database.
    if (!saved && mounted) await _load();
  }

  Future<void> _deletePage(DocumentPage page) async {
    final d = _doc!;
    final last = d.pages.length == 1;
    final ok = await confirmAction(
      context,
      title: last ? 'Xoá trang cuối cùng?' : 'Xoá trang ${page.pageOrder + 1}?',
      message: last
          ? 'Tài liệu chỉ còn 1 trang — xoá trang này sẽ xoá cả tài liệu.'
          : 'PDF sẽ được tạo lại sau khi xoá trang.',
      confirmLabel: 'Xoá',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok) return;
    await _run(() async {
      final updated = await _controller.deletePage(d.id!, page.id!);
      if (!mounted) return;
      if (updated == null) {
        Navigator.of(context).pop();
        showMessage(context, 'Đã xoá tài liệu');
      } else {
        setState(() => _doc = updated);
      }
    });
  }

  Future<void> _savePage(DocumentPage page) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        await Gal.requestPermission(toAlbum: true);
      }
      await Gal.putImage(page.imagePath, album: 'Scan Studio');
      if (mounted) showMessage(context, 'Đã lưu trang vào thư viện ảnh');
    } on GalException catch (e) {
      if (mounted) showMessage(context, 'Lỗi lưu: ${e.type.message}');
    }
  }

  Future<bool> _rebuild() => _run(() async {
    final updated = await _controller.rebuildPdf(_doc!.id!);
    if (!mounted) return;
    setState(() => _doc = updated);
    showMessage(context, 'Đã dựng lại file PDF');
  });

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(appBar: AppBar(), body: const LoadingState());
    }
    final d = _doc;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorState(message: _error ?? 'Không tải được tài liệu'),
      );
    }
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Đổi tên',
            onPressed: _busy ? null : _rename,
            icon: const Icon(Icons.drive_file_rename_outline_rounded),
          ),
          IconButton(
            tooltip: 'Xoá tài liệu',
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoRow('Số trang', '${d.pageCount}'),
                    InfoRow('Dung lượng', Fmt.fileSize(d.fileSize)),
                    InfoRow('Engine', d.engine.label),
                    InfoRow('Tạo lúc', Fmt.dateTime(d.createdAt)),
                    InfoRow('Cập nhật', Fmt.dateTime(d.updatedAt)),
                  ],
                ),
              ),
              if (_pdfMissing) ...[
                const SizedBox(height: 12),
                const InfoNote(
                  warning: true,
                  text:
                      'Không tìm thấy file PDF trên bộ nhớ. Ảnh các trang vẫn '
                      'còn, có thể dựng lại PDF.',
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Dựng lại PDF',
                  icon: Icons.build_rounded,
                  onPressed: _busy ? null : _rebuild,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Xem PDF',
                      icon: Icons.picture_as_pdf_rounded,
                      colors: AppColors.document,
                      onPressed: _busy ? null : _preview,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Chia sẻ',
                      icon: Icons.share_rounded,
                      onPressed: _busy ? null : _share,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SectionTitle('Các trang (${d.pages.length})'),
              Text(
                'Giữ và kéo biểu tượng ≡ để đổi thứ tự trang.',
                style: TextStyle(color: p.textMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: d.pages.length,
                onReorder: _busy ? (_, _) {} : _reorder,
                itemBuilder: (context, i) {
                  final pg = d.pages[i];
                  return Padding(
                    key: ValueKey('page-${pg.id}'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      radius: Radii.md,
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 54,
                              height: 70,
                              color: p.surfaceAlt,
                              child: File(pg.imagePath).existsSync()
                                  ? Image.file(
                                      File(pg.imagePath),
                                      fit: BoxFit.cover,
                                      cacheWidth: 160,
                                    )
                                  : Icon(
                                      Icons.broken_image_rounded,
                                      color: p.textMuted,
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Bộ lọc: ${DocFilterX.labelOf(pg.filterType)}',
                                  style: TextStyle(
                                    color: p.textSoft,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Lưu vào thư viện ảnh',
                            onPressed: () => _savePage(pg),
                            icon: const Icon(Icons.download_rounded),
                          ),
                          IconButton(
                            tooltip: 'Xoá trang',
                            onPressed: _busy ? null : () => _deletePage(pg),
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
            ],
          ),
          if (_busy)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x55000000),
                child: LoadingState(message: 'Đang cập nhật PDF...'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Xem trước file PDF thật (render bằng package `printing`).
class PdfPreviewScreen extends StatelessWidget {
  const PdfPreviewScreen({super.key, required this.doc});
  final ScanDocument doc;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: PdfPreview(
        build: (_) => File(doc.filePath).readAsBytes(),
        pdfFileName: '${doc.title}.pdf',
        allowPrinting: false,
        allowSharing: false,
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        loadingWidget: const LoadingState(message: 'Đang hiển thị PDF...'),
        onError: (context, error) => const ErrorState(
          message: 'Không hiển thị được PDF. File có thể đã bị hỏng.',
        ),
      ),
    );
  }
}
