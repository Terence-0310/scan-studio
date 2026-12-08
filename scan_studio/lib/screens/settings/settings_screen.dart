import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/screens/history/history_screen.dart';
import 'package:scan_studio/screens/intro/onboarding_screen.dart';
import 'package:scan_studio/screens/presentation/demo_check_screen.dart';
import 'package:scan_studio/screens/presentation/presentation_screen.dart';
import 'package:scan_studio/screens/presentation/samples_screen.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/export_service.dart';
import 'package:scan_studio/widgets/common.dart';

/// Tab "Cài đặt": giao diện, chế độ báo cáo HUTECH, dữ liệu, thông tin đồ án.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _replayOnboarding(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.seenKey, false);
    if (!context.mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute(const OnboardingScreen()), (_) => false);
  }

  Future<void> _export(BuildContext context, ExportFormat format) async {
    final records = AppServices.instance.history.records.value;
    if (records.isEmpty) {
      showMessage(context, 'Lịch sử đang trống, chưa có gì để xuất');
      return;
    }
    try {
      await ExportService.exportAndShare(records, format);
    } catch (e) {
      if (context.mounted) showMessage(context, describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          // --------------------------------------------------- Báo cáo
          const SettingsGroup('Báo cáo giữa kỳ HUTECH'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.co_present_rounded),
                  title: const Text('Chế độ báo cáo'),
                  subtitle: const Text('Giới thiệu 5 đề tài theo thứ tự'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const PresentationScreen())),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.fact_check_rounded),
                  title: const Text('Kiểm tra khả năng demo'),
                  subtitle: const Text('Camera, quyền, Play Services, DB, PDF'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const DemoCheckScreen())),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.qr_code_2_rounded),
                  title: const Text('Bộ mã mẫu offline'),
                  subtitle: const Text('QR, barcode, tài liệu để demo'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const SamplesScreen())),
                ),
              ],
            ),
          ),

          // --------------------------------------------------- Giao diện
          const SettingsGroup('Giao diện'),
          AppCard(
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.instance.mode,
              builder: (context, mode, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Chế độ hiển thị'),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded, size: 18),
                          label: Text('Sáng'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded, size: 18),
                          label: Text('Tối'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded, size: 18),
                          label: Text('Hệ thống'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) =>
                          ThemeController.instance.set(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --------------------------------------------------- Dữ liệu
          const SettingsGroup('Dữ liệu'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.table_view_rounded),
                  title: const Text('Xuất lịch sử (CSV)'),
                  subtitle: const Text('Mở được bằng Excel'),
                  onTap: () => _export(context, ExportFormat.csv),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.data_object_rounded),
                  title: const Text('Xuất lịch sử (JSON)'),
                  onTap: () => _export(context, ExportFormat.json),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Xoá toàn bộ lịch sử quét',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  onTap: () => HistoryScreen.confirmClear(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
            child: Text(
              'Dữ liệu lưu trong SQLite trên máy, không gửi lên máy chủ nào. '
              'Chỉ rời máy khi bạn chủ động chia sẻ.',
              style: TextStyle(color: p.textMuted, fontSize: 12.5, height: 1.4),
            ),
          ),

          // --------------------------------------------------- Đồ án
          const SettingsGroup('Thông tin đồ án'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const GradientIcon(
                      icon: Icons.qr_code_scanner_rounded,
                      colors: AppColors.brand,
                      size: 48,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '${AppInfo.appName} ${AppInfo.version}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            AppInfo.topic,
                            style: TextStyle(color: p.textSoft, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const InfoRow('Sinh viên', AppInfo.studentName),
                const InfoRow('MSSV', AppInfo.studentId),
                const InfoRow('Môn học', AppInfo.course),
                const InfoRow('Trường', AppInfo.school),
                const SizedBox(height: 8),
                for (final f in features)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        GradientIcon(
                          icon: f.icon,
                          colors: f.colors,
                          size: 34,
                          glow: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${f.index}. ${f.title}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                f.packageName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // --------------------------------------------------- Nguồn
          const SettingsGroup('Nguồn tham khảo & giấy phép'),
          const AppCard(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.water_rounded),
                  title: Text('Flutter-Splash-Screen-Animation'),
                  subtitle: Text('afgprogrammer · Apache-2.0'),
                ),
                InsetDivider(),
                ListTile(
                  leading: Icon(Icons.view_carousel_rounded),
                  title: Text('Flutter-App-Intro-With-Indicator'),
                  subtitle: Text('afgprogrammer · Apache-2.0'),
                ),
                InsetDivider(),
                ListTile(
                  leading: Icon(Icons.font_download_rounded),
                  title: Text('Font Be Vietnam Pro'),
                  subtitle: Text('Google Fonts · SIL Open Font License'),
                ),
              ],
            ),
          ),

          // --------------------------------------------------- Tiện ích
          const SettingsGroup('Khác'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.replay_rounded),
              title: const Text('Xem lại màn hình giới thiệu'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _replayOnboarding(context),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppInfo.appName} · phiên bản ${AppInfo.version} '
              '(build ${AppInfo.buildNumber})',
              style: TextStyle(color: p.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
