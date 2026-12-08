import 'package:flutter/material.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/scan_repository.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/export_service.dart';
import 'package:scan_studio/widgets/common.dart';
import 'package:scan_studio/widgets/history_tile.dart';

/// Khoảng thời gian lọc lịch sử.
enum DateRange { all, today, week, month }

extension DateRangeX on DateRange {
  String get label => switch (this) {
    DateRange.all => 'Mọi lúc',
    DateRange.today => 'Hôm nay',
    DateRange.week => '7 ngày',
    DateRange.month => '30 ngày',
  };

  /// Mốc bắt đầu (null = không giới hạn).
  DateTime? from(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      DateRange.all => null,
      DateRange.today => today,
      DateRange.week => today.subtract(const Duration(days: 6)),
      DateRange.month => today.subtract(const Duration(days: 29)),
    };
  }
}

/// Tab "Lịch sử": tìm kiếm, lọc theo công cụ / ngày / yêu thích,
/// chọn nhiều để xoá, vuốt trái để xoá (có hoàn tác), xuất file.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  /// Xoá toàn bộ lịch sử — luôn hỏi xác nhận trước.
  static Future<void> confirmClear(BuildContext context) async {
    final history = AppServices.instance.history;
    if (history.records.value.isEmpty) {
      showMessage(context, 'Lịch sử đang trống');
      return;
    }
    final ok = await confirmAction(
      context,
      title: 'Xoá toàn bộ lịch sử?',
      message:
          'Tất cả ${history.records.value.length} kết quả quét sẽ bị xoá và '
          'không thể khôi phục. Tài liệu đã lưu không bị ảnh hưởng.',
      confirmLabel: 'Xoá hết',
      icon: Icons.delete_sweep_rounded,
      destructive: true,
    );
    if (ok) {
      await history.clear();
      if (context.mounted) showMessage(context, 'Đã xoá lịch sử');
    }
  }

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _history = AppServices.instance.history;
  final _searchCtrl = TextEditingController();

  String? _source;
  DateRange _range = DateRange.all;
  bool _favorites = false;

  /// id các bản ghi đang được chọn (chế độ chọn nhiều).
  final Set<int> _selected = {};
  bool get _selecting => _selected.isNotEmpty;

  late Future<List<ScanRecord>> _future;

  ScanQuery get _query => ScanQuery(
    keyword: _searchCtrl.text,
    source: _source,
    from: _range.from(DateTime.now()),
    favoritesOnly: _favorites,
  );

  @override
  void initState() {
    super.initState();
    _future = _history.search(_query);
    // Khi lịch sử thay đổi (quét mới, xoá...) thì truy vấn lại.
    _history.records.addListener(_refresh);
  }

  @override
  void dispose() {
    _history.records.removeListener(_refresh);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _future = _history.search(_query);
      final ids = {for (final r in _history.records.value) r.id};
      _selected.removeWhere((id) => !ids.contains(id));
    });
  }

  void _toggleSelect(ScanRecord r) {
    final id = r.id;
    if (id == null) return;
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  Future<void> _deleteSelected() async {
    final n = _selected.length;
    final ok = await confirmAction(
      context,
      title: 'Xoá $n mục đã chọn?',
      message: 'Các kết quả đã chọn sẽ bị xoá khỏi lịch sử.',
      confirmLabel: 'Xoá',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok) return;
    await _history.removeMany(_selected.toList());
    if (!mounted) return;
    setState(_selected.clear);
    showMessage(context, 'Đã xoá $n mục');
  }

  Future<void> _deleteOne(ScanRecord r) async {
    await _history.remove(r);
    if (!mounted) return;
    showMessage(
      context,
      'Đã xoá 1 mục',
      action: SnackBarAction(
        label: 'HOÀN TÁC',
        // Thêm lại đúng nội dung + thời điểm cũ.
        onPressed: () => _history.add(
          ScanRecord(
            value: r.value,
            format: r.format,
            source: r.source,
            time: r.time,
            type: r.type,
            isFavorite: r.isFavorite,
          ),
        ),
      ),
    );
  }

  Future<void> _export(ExportFormat f, List<ScanRecord> shown) async {
    if (shown.isEmpty) {
      showMessage(context, 'Không có bản ghi nào để xuất');
      return;
    }
    await ExportService.exportAndShare(shown, f);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: _selecting
          ? AppBar(
              leading: IconButton(
                tooltip: 'Bỏ chọn',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(_selected.clear),
              ),
              title: Text('Đã chọn ${_selected.length}'),
              actions: [
                IconButton(
                  tooltip: 'Xoá mục đã chọn',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _deleteSelected,
                ),
              ],
            )
          : AppBar(
              automaticallyImplyLeading: Navigator.of(context).canPop(),
              title: const Text('Lịch sử quét'),
              actions: [
                FutureBuilder<List<ScanRecord>>(
                  future: _future,
                  builder: (context, snap) => PopupMenuButton<String>(
                    tooltip: 'Tuỳ chọn',
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (v) => switch (v) {
                      'csv' => _export(ExportFormat.csv, snap.data ?? []),
                      'json' => _export(ExportFormat.json, snap.data ?? []),
                      _ => HistoryScreen.confirmClear(context),
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'csv',
                        child: Text('Xuất danh sách đang lọc (CSV)'),
                      ),
                      PopupMenuItem(
                        value: 'json',
                        child: Text('Xuất danh sách đang lọc (JSON)'),
                      ),
                      PopupMenuItem(
                        value: 'clear',
                        child: Text('Xoá toàn bộ lịch sử'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      body: Column(
        children: [
          // ------------------------------------------------ Tìm kiếm
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _refresh(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Tìm theo nội dung mã...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Xoá từ khoá',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          _refresh();
                        },
                      ),
                filled: true,
                fillColor: p.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  borderSide: BorderSide(color: p.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  borderSide: BorderSide(color: p.border),
                ),
              ),
            ),
          ),
          // ------------------------------------------------ Bộ lọc
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _FilterChip(
                  label: _range.label,
                  icon: Icons.event_rounded,
                  selected: _range != DateRange.all,
                  onTap: _pickRange,
                ),
                _FilterChip(
                  label: 'Yêu thích',
                  icon: Icons.star_rounded,
                  selected: _favorites,
                  onTap: () {
                    _favorites = !_favorites;
                    _refresh();
                  },
                ),
                _FilterChip(
                  label: 'Mọi công cụ',
                  selected: _source == null,
                  onTap: () {
                    _source = null;
                    _refresh();
                  },
                ),
                for (final s in ScanSource.all)
                  _FilterChip(
                    label: s,
                    selected: _source == s,
                    onTap: () {
                      _source = _source == s ? null : s;
                      _refresh();
                    },
                  ),
              ],
            ),
          ),
          // ------------------------------------------------ Danh sách
          Expanded(
            child: FutureBuilder<List<ScanRecord>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorState(
                    message: 'Không đọc được lịch sử từ database.',
                    onRetry: _refresh,
                  );
                }
                final shown = snap.data;
                if (shown == null) return const LoadingState();
                if (shown.isEmpty) return _empty();
                return _list(shown);
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange() async {
    final picked = await showModalBottomSheet<DateRange>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in DateRange.values)
              ListTile(
                leading: Icon(
                  r == _range
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: r == _range ? AppColors.primary : null,
                ),
                title: Text(r.label),
                onTap: () => Navigator.pop(context, r),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      _range = picked;
      _refresh();
    }
  }

  Widget _empty() {
    final filtered =
        _searchCtrl.text.isNotEmpty ||
        _source != null ||
        _favorites ||
        _range != DateRange.all;
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(
          icon: filtered ? Icons.filter_alt_off_rounded : Icons.history_rounded,
          title: filtered ? 'Không có kết quả phù hợp' : 'Chưa có kết quả nào',
          subtitle: filtered
              ? 'Thử đổi từ khoá hoặc bỏ bớt bộ lọc.'
              : 'Mã bạn quét bằng Mobile Scanner, ML Kit\n'
                    'hoặc Simple Scanner sẽ hiện ở đây.',
        ),
      ),
    );
  }

  Widget _list(List<ScanRecord> shown) {
    final p = context.p;
    // Gom nhóm theo ngày (danh sách đã sắp xếp mới nhất trước).
    final items = <Object>[];
    String? last;
    for (final r in shown) {
      final g = Fmt.dayGroup(r.time);
      if (g != last) {
        items.add(g);
        last = g;
      }
      items.add(r);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${shown.length} kết quả · nhấn giữ để chọn nhiều',
              style: TextStyle(color: p.textMuted, fontSize: 12),
            ),
          );
        }
        final it = items[i - 1];
        if (it is String) {
          return Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 10),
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
        final tile = HistoryTile(
          record: r,
          selecting: _selecting,
          selected: _selected.contains(r.id),
          onTap: _selecting ? () => _toggleSelect(r) : null,
          onLongPress: () => _toggleSelect(r),
        );
        if (_selecting) return tile;
        return Dismissible(
          key: ValueKey('scan-${r.id}'),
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
          onDismissed: (_) => _deleteOne(r),
          child: tile,
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : context.p.textSoft,
              ),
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
        onSelected: (_) => onTap(),
      ),
    );
  }
}
