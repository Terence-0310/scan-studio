import 'dart:io';

import 'package:flutter/material.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/screens/documents/document_detail_screen.dart';
import 'package:scan_studio/screens/home/home_screen.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/widgets/common.dart';

/// Tab "Tài liệu": danh sách tài liệu đã quét và lưu lâu dài
/// (ảnh + PDF trong bộ nhớ ứng dụng, thông tin trong SQLite).
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppServices.instance.documents;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: const Text('Tài liệu'),
        actions: [
          IconButton(
            tooltip: 'Quét tài liệu mới',
            icon: const Icon(Icons.document_scanner_rounded),
            onPressed: () => HomeScreen.openFeature(context, features[4]),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ValueListenableBuilder<List<ScanDocument>>(
        valueListenable: controller.documents,
        builder: (context, docs, _) {
          if (docs.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    EmptyState(
                      icon: Icons.folder_open_rounded,
                      color: AppColors.document.last,
                      title: 'Chưa có tài liệu nào',
                      subtitle:
                          'Tài liệu quét bằng Đề tài 5 được lưu ở đây,\n'
                          'mở lại được kể cả sau khi tắt ứng dụng.',
                    ),
                    PrimaryButton(
                      label: 'Quét tài liệu',
                      icon: Icons.document_scanner_rounded,
                      colors: AppColors.document,
                      onPressed: () =>
                          HomeScreen.openFeature(context, features[4]),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => DocumentCard(doc: docs[i]),
          );
        },
      ),
    );
  }
}

/// Thẻ tài liệu: ảnh bìa + tên + số trang + dung lượng + engine.
class DocumentCard extends StatelessWidget {
  const DocumentCard({super.key, required this.doc});
  final ScanDocument doc;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final missing = !File(doc.filePath).existsSync();
    final cover = doc.coverPath;
    return AppCard(
      radius: Radii.md,
      padding: const EdgeInsets.all(12),
      onTap: () =>
          Navigator.of(context)
              .push(fadeRoute(DocumentDetailScreen(documentId: doc.id!))),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 58,
              height: 76,
              color: p.surfaceAlt,
              child: cover != null && File(cover).existsSync()
                  ? Image.file(File(cover), fit: BoxFit.cover, cacheWidth: 160)
                  : Icon(Icons.description_rounded, color: p.textMuted),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${doc.pageCount} trang · ${Fmt.fileSize(doc.fileSize)} · '
                  '${Fmt.date(doc.updatedAt)}',
                  style: TextStyle(color: p.textSoft, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Tag(
                      doc.engine.label,
                      color: doc.engine == DocEngine.googleMlKit
                          ? AppColors.primary
                          : AppColors.secondary,
                    ),
                    if (missing)
                      const Tag('Thiếu file PDF', color: AppColors.danger),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textMuted),
        ],
      ),
    );
  }
}
