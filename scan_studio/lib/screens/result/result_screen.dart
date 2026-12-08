import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/widgets/common.dart';

/// Hành động gợi ý cho một loại nội dung.
class ResultAction {
  const ResultAction({
    required this.label,
    required this.icon,
    required this.uri,
    this.confirm,
  });

  final String label;
  final IconData icon;
  final Uri uri;

  /// Nếu khác null: hỏi xác nhận trước khi mở (vd. liên kết web).
  final String? confirm;

  /// Chọn hành động phù hợp với nội dung. Trả về null nếu không có hành động
  /// an toàn nào (vd. văn bản thường, liên kết có scheme lạ).
  ///
  /// Lưu ý bảo mật: KHÔNG tự động mở gì khi vừa quét — người dùng phải bấm
  /// nút; liên kết web còn phải xác nhận thêm một lần.
  static ResultAction? forRecord(ScanRecord r) {
    if (r.isDocument) return null;
    final v = r.value;
    switch (r.type) {
      case ContentType.url:
        final uri = ContentParser.safeWebUri(v);
        if (uri == null) return null;
        return ResultAction(
          label: 'Mở website',
          icon: Icons.open_in_new_rounded,
          uri: uri,
          confirm:
              'Bạn sắp mở trang:\n${uri.host}\n\n'
              'Chỉ mở nếu bạn tin tưởng nguồn của mã QR này.',
        );
      case ContentType.phone:
        final uri = ContentParser.phoneUri(v);
        return uri == null
            ? null
            : ResultAction(
                label: 'Mở trình gọi điện',
                icon: Icons.call_rounded,
                uri: uri,
              );
      case ContentType.email:
        final uri = ContentParser.emailUri(v);
        return uri == null
            ? null
            : ResultAction(
                label: 'Soạn email',
                icon: Icons.edit_rounded,
                uri: uri,
              );
      case ContentType.sms:
        final uri = ContentParser.smsUri(v);
        return uri == null
            ? null
            : ResultAction(
                label: 'Soạn tin nhắn',
                icon: Icons.sms_rounded,
                uri: uri,
              );
      case ContentType.geo:
        final uri = Uri.tryParse(v.trim());
        return uri == null
            ? null
            : ResultAction(
                label: 'Mở bản đồ',
                icon: Icons.map_rounded,
                uri: uri,
                confirm: 'Mở ứng dụng bản đồ với vị trí trong mã?',
              );
      case ContentType.product:
        return ResultAction(
          label: 'Tra cứu sản phẩm',
          icon: Icons.search_rounded,
          uri: Uri.https('www.google.com', '/search', {'q': v.trim()}),
          confirm:
              'Mã sản phẩm sẽ được gửi tới Google Search để tra cứu. '
              'Tiếp tục?',
        );
      default:
        return null;
    }
  }
}

/// Màn hình hiển thị kết quả quét — dùng chung cho mọi đề tài.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.record, this.colors});

  final ScanRecord record;
  final List<Color>? colors;

  static Future<void> open(
    BuildContext context,
    ScanRecord record, {
    List<Color>? colors,
  }) =>
      Navigator.of(context)
          .push(fadeRoute(ResultScreen(record: record, colors: colors)));

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late ScanRecord _record = widget.record;
  bool _showPassword = false;

  List<Color> get _colors {
    if (widget.colors != null) return widget.colors!;
    for (final f in features) {
      if (f.source == _record.source) return f.colors;
    }
    return AppColors.brand;
  }

  Future<void> _runAction(ResultAction a) async {
    if (a.confirm != null) {
      final ok = await confirmAction(
        context,
        title: a.label,
        message: a.confirm!,
        confirmLabel: 'Mở',
        icon: a.icon,
      );
      if (!ok) return;
    }
    try {
      final ok = await launchUrl(a.uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        showMessage(context, 'Không có ứng dụng nào mở được nội dung này');
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Không mở được nội dung này');
    }
  }

  Future<void> _toggleFavorite() async {
    final updated = await AppServices.instance.history.toggleFavorite(_record);
    if (!mounted) return;
    setState(() => _record = updated);
    showMessage(
      context,
      updated.isFavorite ? 'Đã thêm vào Yêu thích' : 'Đã bỏ khỏi Yêu thích',
    );
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Xoá kết quả này?',
      message: 'Bản ghi sẽ bị xoá khỏi lịch sử quét.',
      confirmLabel: 'Xoá',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok) return;
    await AppServices.instance.history.remove(_record);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final c = _colors;
    final r = _record;
    final action = ResultAction.forRecord(r);
    final saved = r.id != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kết quả quét'),
        actions: [
          if (saved)
            IconButton(
              tooltip: r.isFavorite ? 'Bỏ yêu thích' : 'Yêu thích',
              onPressed: _toggleFavorite,
              icon: Icon(
                r.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: r.isFavorite ? AppColors.warning : null,
              ),
            ),
          if (saved)
            IconButton(
              tooltip: 'Xoá khỏi lịch sử',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // ------------------------------------------------ Thẻ tiêu đề
          FadeInDown(
            duration: const Duration(milliseconds: 350),
            from: 16,
            child: AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  GradientIcon(icon: r.icon, colors: c, size: 72),
                  const SizedBox(height: 14),
                  Text(
                    r.label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Fmt.dateTime(r.time),
                    style: TextStyle(color: p.textMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Tag(r.format, color: c.last, mono: true),
                      Tag(r.source),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ------------------------------------------------ Nội dung
          FadeInUp(
            delay: const Duration(milliseconds: 80),
            duration: const Duration(milliseconds: 350),
            from: 16,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FieldLabel(
                    r.type == ContentType.wifi ? 'Thông tin Wi-Fi' : 'Nội dung',
                    trailing: IconButton(
                      tooltip: 'Sao chép',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => copyToClipboard(context, r.value),
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: p.textSoft,
                      ),
                    ),
                  ),
                  ..._details(r),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // ------------------------------------------------ Hành động
          if (action != null) ...[
            PrimaryButton(
              label: action.label,
              icon: action.icon,
              colors: c,
              onPressed: () => _runAction(action),
            ),
            const SizedBox(height: 12),
          ] else if (r.type == ContentType.url) ...[
            const InfoNote(
              warning: true,
              text:
                  'Liên kết này không dùng giao thức http/https hợp lệ nên '
                  'ứng dụng không mở để đảm bảo an toàn.',
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Sao chép',
                  icon: Icons.copy_rounded,
                  onPressed: () => copyToClipboard(context, r.value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SecondaryButton(
                  label: 'Chia sẻ',
                  icon: Icons.share_rounded,
                  onPressed: () =>
                      SharePlus.instance.share(ShareParams(text: r.value)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Phần nội dung chi tiết theo từng loại.
  List<Widget> _details(ScanRecord r) {
    switch (r.type) {
      case ContentType.wifi:
        final w = ContentParser.parseWifi(r.value);
        if (w == null) break;
        return [
          _Field('Tên mạng (SSID)', w.ssid.isEmpty ? '(trống)' : w.ssid),
          _Field('Bảo mật', w.security),
          _Field(
            'Mật khẩu',
            !w.hasPassword
                ? '(không có)'
                : (_showPassword ? w.password : '•' * w.password.length),
            trailing: w.hasPassword
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _showPassword
                            ? 'Ẩn mật khẩu'
                            : 'Hiện mật khẩu',
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 20,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Chép mật khẩu',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => copyToClipboard(context, w.password),
                        icon: const Icon(Icons.key_rounded, size: 20),
                      ),
                    ],
                  )
                : null,
          ),
          if (w.hidden) const _Field('Mạng ẩn', 'Có'),
        ];
      case ContentType.contact:
        final ct = ContentParser.parseContact(r.value);
        if (ct == null) break;
        return [
          if (ct.name.isNotEmpty) _Field('Họ tên', ct.name),
          if (ct.organization.isNotEmpty) _Field('Tổ chức', ct.organization),
          for (final ph in ct.phones) _Field('Điện thoại', ph),
          for (final e in ct.emails) _Field('Email', e),
        ];
      case ContentType.sms:
        final s = ContentParser.parseSms(r.value);
        if (s == null) break;
        return [
          _Field('Số nhận', s.number),
          if (s.message.isNotEmpty) _Field('Nội dung', s.message),
        ];
      default:
        break;
    }
    return [
      SelectableText(
        r.value,
        style: const TextStyle(fontSize: 16.5, height: 1.45),
      ),
      if (r.source == ScanSource.simple && r.format == ScanRecord.unknownFormat)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            'simple_barcode_scanner chỉ trả về chuỗi kết quả, không cho biết '
            'loại mã nên định dạng được ghi là "${ScanRecord.unknownFormat}".',
            style: TextStyle(color: context.p.textMuted, fontSize: 12.5),
          ),
        ),
    ];
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.trailing});
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.fromLTRB(14, 10, trailing == null ? 14 : 4, 10),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: TextStyle(color: p.textSoft, fontSize: 13),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
