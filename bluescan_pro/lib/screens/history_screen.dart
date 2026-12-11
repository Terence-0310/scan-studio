import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/scan_item.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  final List<ScanItem> items;
  final ValueChanged<String> onCopyItem;
  final ValueChanged<String> onOpenUrl;
  final ValueChanged<String> onDeleteItem;

  const HistoryScreen({
    super.key,
    required this.items,
    required this.onCopyItem,
    required this.onOpenUrl,
    required this.onDeleteItem,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  ScanCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.where((item) {
      final matchesCat =
          _selectedCategory == null || item.category == _selectedCategory;
      final q = _query.toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.rawCode.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lịch sử quét mã',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Tìm theo tên hoặc chuỗi mã...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildChip('Tất cả', null),
                    _buildChip('Mã vạch', ScanCategory.productBarcode),
                    _buildChip('Thanh toán', ScanCategory.paymentQr),
                    _buildChip('Website', ScanCategory.webUrl),
                    _buildChip('Văn bản', ScanCategory.textNote),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Không tìm thấy kết quả phù hợp',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final item = filtered[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${item.rawCode}\n${DateFormat('dd/MM/yyyy HH:mm').format(item.scannedAt)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        isThreeLine: true,
                        trailing: Wrap(
                          spacing: 2,
                          children: [
                            if (item.category == ScanCategory.webUrl)
                              IconButton(
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 20,
                                  color: AppTheme.primaryBlue,
                                ),
                                onPressed: () => widget.onOpenUrl(item.rawCode),
                              ),
                            IconButton(
                              icon: const Icon(Icons.copy_rounded, size: 20),
                              onPressed: () => widget.onCopyItem(item.rawCode),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => widget.onDeleteItem(item.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildChip(String label, ScanCategory? category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: AppTheme.primaryBlue,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        onSelected: (_) => setState(() => _selectedCategory = category),
      ),
    );
  }
}
