import 'package:flutter/foundation.dart';

import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/repositories/document_repository.dart';

/// Trạng thái danh sách tài liệu cho tab "Tài liệu".
class DocumentsController {
  DocumentsController(this.repo);

  final DocumentRepository repo;

  final ValueNotifier<List<ScanDocument>> documents = ValueNotifier(const []);

  Future<void> load() async {
    documents.value = await repo.getAll();
  }

  Future<ScanDocument> create({
    required String title,
    required DocEngine engine,
    required List<PageDraft> drafts,
  }) async {
    final doc = await repo.create(title: title, engine: engine, drafts: drafts);
    await load();
    return doc;
  }

  Future<ScanDocument?> get(int id) => repo.getById(id);

  Future<void> rename(int id, String title) async {
    await repo.rename(id, title);
    await load();
  }

  Future<void> delete(int id) async {
    await repo.delete(id);
    await load();
  }

  Future<ScanDocument> reorder(int id, List<int> pageIds) async {
    final doc = await repo.reorderPages(id, pageIds);
    await load();
    return doc;
  }

  Future<ScanDocument?> deletePage(int id, int pageId) async {
    final doc = await repo.deletePage(id, pageId);
    await load();
    return doc;
  }

  Future<ScanDocument> rebuildPdf(int id) async {
    final doc = await repo.rebuildPdf(id);
    await load();
    return doc;
  }
}
