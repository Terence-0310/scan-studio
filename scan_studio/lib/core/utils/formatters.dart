/// Các hàm định dạng hiển thị dùng chung (ngày giờ, dung lượng, thời lượng).
class Fmt {
  Fmt._();

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 14:05 · 08/12/2026
  static String dateTime(DateTime t) =>
      '${_two(t.hour)}:${_two(t.minute)} · ${date(t)}';

  /// 08/12/2026
  static String date(DateTime t) => '${_two(t.day)}/${_two(t.month)}/${t.year}';

  /// 14:05 · 08/12
  static String shortDateTime(DateTime t) =>
      '${_two(t.hour)}:${_two(t.minute)} · ${_two(t.day)}/${_two(t.month)}';

  /// 01:07 (phút:giây) — dùng cho đồng hồ quay video.
  static String clock(Duration d) =>
      '${_two(d.inMinutes)}:${_two(d.inSeconds % 60)}';

  /// 1.2 MB, 340 KB, 12 B
  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  /// Nhóm ngày cho danh sách lịch sử: Hôm nay / Hôm qua / dd/MM/yyyy.
  static String dayGroup(DateTime t, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final d0 = DateTime(n.year, n.month, n.day);
    final d = DateTime(t.year, t.month, t.day);
    final diff = d0.difference(d).inDays;
    if (diff <= 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    return date(t);
  }
}
