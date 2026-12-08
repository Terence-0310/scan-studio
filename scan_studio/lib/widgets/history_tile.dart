import 'package:flutter/material.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/screens/result/result_screen.dart';
import 'package:scan_studio/widgets/common.dart';

/// Một dòng lịch sử — dùng ở Trang chủ và tab Lịch sử.
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.record,
    this.selected = false,
    this.selecting = false,
    this.onTap,
    this.onLongPress,
  });

  final ScanRecord record;

  /// Đang ở chế độ chọn nhiều và dòng này được chọn.
  final bool selected;
  final bool selecting;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Màu đại diện của công cụ đã tạo bản ghi.
  static Color colorFor(String source) {
    for (final f in features) {
      if (f.source == source) return f.colors.last;
    }
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final color = colorFor(record.source);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onLongPress: onLongPress,
        child: AppCard(
          radius: Radii.md,
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          borderColor: selected ? AppColors.primary : null,
          color: selected ? AppColors.primary.withValues(alpha: .08) : null,
          onTap: onTap ?? () => ResultScreen.open(context, record),
          child: Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: selecting
                    ? Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        key: ValueKey(selected),
                        color: selected ? AppColors.primary : p.textMuted,
                        size: 28,
                      )
                    : Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(record.icon, color: color, size: 22),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${record.label} · ${record.source} · '
                      '${Fmt.shortDateTime(record.time)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (record.isFavorite)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.star_rounded,
                    color: AppColors.warning,
                    size: 20,
                  ),
                ),
              if (!selecting)
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
