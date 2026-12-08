import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

/// Tab "Lịch sử": nhóm theo ngày, lọc theo nguồn, vuốt trái để xoá.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  static Future<void> confirmClear(BuildContext context) async {
    if (HistoryService.instance.records.value.isEmpty) {
      showMessage(context, 'Lịch sử đang trống');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.delete_sweep_rounded,
          color: AppColors.danger,
          size: 32,
        ),
        title: const Text('Xoá toàn bộ lịch sử?'),
        content: const Text(
          'Tất cả kết quả quét đã lưu sẽ bị xoá và không thể khôi phục.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await HistoryService.instance.clear();
      if (context.mounted) showMessage(context, 'Đã xoá lịch sử');
    }
  }

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _source; // null = tất cả

  String _groupOf(DateTime t) {
    final now = DateTime.now();
    final d0 = DateTime(now.year, now.month, now.day);
    final d = DateTime(t.year, t.month, t.day);
    final diff = d0.difference(d).inDays;
    if (diff <= 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    return 'Trước đó';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: const Text('Lịch sử quét'),
        actions: [
          IconButton(
            tooltip: 'Xoá tất cả',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => HistoryScreen.confirmClear(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ValueListenableBuilder<List<ScanRecord>>(
        valueListenable: HistoryService.instance.records,
        builder: (context, records, _) {
          if (records.isEmpty) {
            return Center(
              child: FadeInUp(
                from: 30,
                child: const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Chưa có kết quả nào',
                  subtitle: 'Các mã bạn quét bằng Mobile Scanner, ML Kit\nhoặc Simple Scanner sẽ hiện ở đây.',
                ),
              ),
            );
          }

          final sources = <String>{for (final r in records) r.source}.toList();
          if (_source != null && !sources.contains(_source)) _source = null;
          final shown = _source == null
              ? records
              : records.where((r) => r.source == _source).toList();

          // Gom nhóm theo ngày (danh sách đã sắp xếp mới nhất trước).
          final items = <Object>[];
          String? last;
          for (final r in shown) {
            final g = _groupOf(r.time);
            if (g != last) {
              items.add(g);
              last = g;
            }
            items.add(r);
          }

          return Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _chip('Tất cả (${records.length})', null),
                    for (final s in sources)
                      _chip(
                        '$s (${records.where((r) => r.source == s).length})',
                        s,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final it = items[i];
                    if (it is String) {
                      return Padding(
                        padding: EdgeInsets.only(
                          top: i == 0 ? 4 : 14,
                          bottom: 10,
                        ),
                        child: Text(
                          it.toUpperCase(),
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8,
                          ),
                        ),
                      );
                    }
                    final r = it as ScanRecord;
                    return FadeInUp(
                      delay: Duration(milliseconds: 30 * (i.clamp(0, 10))),
                      duration: const Duration(milliseconds: 350),
                      from: 20,
                      child: Dismissible(
                        key: ValueKey(
                          '${r.time.microsecondsSinceEpoch}-${r.value}',
                        ),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(Radii.md),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Xoá',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.delete_rounded, color: Colors.white),
                            ],
                          ),
                        ),
                        onDismissed: (_) {
                          HistoryService.instance.remove(r);
                          showMessage(context, 'Đã xoá 1 mục');
                        },
                        child: HistoryTile(record: r),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final selected = _source == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          fontFamily: AppTheme.font,
          color: selected ? Colors.white : context.p.text,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : context.p.border,
        ),
        onSelected: (_) => setState(() => _source = value),
      ),
    );
  }
}
