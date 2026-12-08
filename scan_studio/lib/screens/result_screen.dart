import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/feature.dart';
import '../models/scan_record.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Màn hình hiển thị kết quả quét — dùng chung cho mọi đề tài.
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.record, this.colors});

  final ScanRecord record;
  final List<Color>? colors;

  static Future<void> open(
    BuildContext context,
    ScanRecord record, {
    List<Color>? colors,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => ResultScreen(record: record, colors: colors),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .08),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
    );
  }

  Uri? get _actionUri {
    if (record.format == 'DOCUMENT') return null;
    final v = record.value.trim();
    switch (record.type) {
      case ContentType.url:
        return Uri.tryParse(
          v.toLowerCase().startsWith('www.') ? 'https://$v' : v,
        );
      case ContentType.phone:
        return Uri.tryParse(v);
      case ContentType.email:
        return Uri.tryParse(
          v.toLowerCase().startsWith('mailto:') ? v : 'mailto:$v',
        );
      case ContentType.product:
        return Uri.https('www.google.com', '/search', {'q': v});
      case ContentType.geo:
        return Uri.tryParse(v);
      case ContentType.text:
        return Uri.https('www.google.com', '/search', {'q': v});
      default:
        return null;
    }
  }

  String get _actionLabel => switch (record.type) {
    ContentType.url => 'Mở liên kết',
    ContentType.phone => 'Gọi điện',
    ContentType.email => 'Gửi email',
    ContentType.geo => 'Mở bản đồ',
    _ => 'Tìm trên Google',
  };

  /// Tách thông tin Wi-Fi: WIFI:T:WPA;S:ten;P:matkhau;;
  Map<String, String>? get _wifiInfo {
    if (record.type != ContentType.wifi) return null;
    final body = record.value.substring(5);
    final map = <String, String>{};
    for (final part in body.split(';')) {
      final i = part.indexOf(':');
      if (i > 0) map[part.substring(0, i)] = part.substring(i + 1);
    }
    return {
      'Tên mạng (SSID)': map['S'] ?? '',
      'Mật khẩu': map['P'] ?? '(không có)',
      'Bảo mật': map['T'] ?? 'nopass',
    };
  }

  List<Color> _colorsFor() {
    if (colors != null) return colors!;
    for (final f in features) {
      if (f.title == record.source) return f.colors;
    }
    if (record.source == 'ML Kit') return AppColors.mlkit;
    return AppColors.brand;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final c = _colorsFor();
    final uri = _actionUri;
    final wifi = _wifiInfo;
    final t = record.time;
    String two(int v) => v.toString().padLeft(2, '0');
    final time =
        '${two(t.hour)}:${two(t.minute)} · ${two(t.day)}/${two(t.month)}/${t.year}';

    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả quét')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // ------------------------------------------------ Thẻ tiêu đề
          FadeInDown(
            duration: const Duration(milliseconds: 450),
            from: 20,
            child: AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  ZoomIn(
                    duration: const Duration(milliseconds: 500),
                    child: GradientIcon(icon: record.icon, colors: c, size: 76),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    record.label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(color: p.textMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Tag(record.format, color: c.last, mono: true),
                      Tag(record.source),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ------------------------------------------------ Nội dung
          FadeInUp(
            delay: const Duration(milliseconds: 120),
            duration: const Duration(milliseconds: 450),
            from: 24,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FieldLabel(
                    wifi != null ? 'Thông tin Wi-Fi' : 'Nội dung',
                    trailing: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => copyToClipboard(context, record.value),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: p.textSoft,
                        ),
                      ),
                    ),
                  ),
                  if (wifi != null)
                    for (final e in wifi.entries)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceAlt,
                          borderRadius: BorderRadius.circular(Radii.sm),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 124,
                              child: Text(
                                e.key,
                                style: TextStyle(
                                  color: p.textSoft,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Expanded(
                              child: SelectableText(
                                e.value,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                  else
                    SelectableText(
                      record.value,
                      style: const TextStyle(fontSize: 16.5, height: 1.45),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // ------------------------------------------------ Hành động
          if (uri != null)
            FadeInUp(
              delay: const Duration(milliseconds: 220),
              duration: const Duration(milliseconds: 450),
              from: 24,
              child: PrimaryButton(
                label: _actionLabel,
                icon: Icons.open_in_new_rounded,
                colors: c,
                onPressed: () async {
                  final ok = await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!ok && context.mounted) {
                    showMessage(context, 'Không mở được: $uri');
                  }
                },
              ),
            ),
          const SizedBox(height: 12),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            duration: const Duration(milliseconds: 450),
            from: 24,
            child: Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: wifi != null ? 'Chép mật khẩu' : 'Sao chép',
                    icon: Icons.copy_rounded,
                    onPressed: () => copyToClipboard(
                      context,
                      wifi != null ? wifi['Mật khẩu']! : record.value,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SecondaryButton(
                    label: 'Chia sẻ',
                    icon: Icons.share_rounded,
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(text: record.value),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
