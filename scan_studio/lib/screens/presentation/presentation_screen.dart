import 'package:flutter/material.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/constants/report_content.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/screens/home/home_screen.dart';
import 'package:scan_studio/screens/presentation/demo_check_screen.dart';
import 'package:scan_studio/screens/presentation/samples_screen.dart';
import 'package:scan_studio/widgets/common.dart';

/// Chế độ báo cáo giữa kỳ: đi qua 5 đề tài theo đúng thứ tự trình bày.
class PresentationScreen extends StatelessWidget {
  const PresentationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('Chế độ báo cáo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.brand),
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppInfo.reportType} · ${AppInfo.course}',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                SizedBox(height: 6),
                Text(
                  AppInfo.topic,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  '${AppInfo.studentName} · MSSV ${AppInfo.studentId}',
                  style: TextStyle(color: Colors.white),
                ),
                Text(
                  AppInfo.school,
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SettingsGroup('Trình bày theo thứ tự'),
          for (final r in reports)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TopicTile(report: r),
            ),
          const SettingsGroup('Tổng hợp'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.compare_arrows_rounded),
                  title: const Text('So sánh 3 package quét mã'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const ComparisonScreen())),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.quiz_rounded),
                  title: const Text('Câu hỏi vấn đáp'),
                  subtitle: Text(
                    '${reports.fold<int>(0, (s, r) => s + r.questions.length) + generalQuestions.length} câu',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const QuestionsScreen())),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.qr_code_2_rounded),
                  title: const Text('Bộ mã mẫu offline'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const SamplesScreen())),
                ),
                const InsetDivider(),
                ListTile(
                  leading: const Icon(Icons.fact_check_rounded),
                  title: const Text('Kiểm tra khả năng demo'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(const DemoCheckScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mẹo: mở mục này trước khi thuyết trình, chạy "Kiểm tra khả năng '
            'demo", rồi đi lần lượt Đề tài 1 → 5.',
            style: TextStyle(color: p.textMuted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.report});
  final TopicReport report;

  @override
  Widget build(BuildContext context) {
    final f = features[report.featureIndex - 1];
    return AppCard(
      radius: Radii.md,
      padding: const EdgeInsets.all(12),
      onTap: () =>
          Navigator.of(context)
              .push(fadeRoute(TopicReportScreen(report: report))),
      child: Row(
        children: [
          GradientIcon(icon: f.icon, colors: f.colors, size: 46, glow: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ĐỀ TÀI ${f.index}',
                  style: TextStyle(
                    color: f.colors.last,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  f.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  f.packageName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.p.textMuted,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Chạy demo',
            onPressed: () => HomeScreen.openFeature(context, f),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
    );
  }
}

/// Trang báo cáo của 1 đề tài: 14 mục theo yêu cầu.
class TopicReportScreen extends StatelessWidget {
  const TopicReportScreen({super.key, required this.report});
  final TopicReport report;

  @override
  Widget build(BuildContext context) {
    final f = features[report.featureIndex - 1];
    final p = context.p;
    final r = report;
    Widget list(List<String> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7, right: 10),
                  child: Icon(Icons.circle, size: 6, color: f.colors.last),
                ),
                Expanded(child: Text(it, style: const TextStyle(height: 1.45))),
              ],
            ),
          ),
      ],
    );
    Widget text(String t) => Text(t, style: const TextStyle(height: 1.5));

    final sections = <(String, Widget)>[
      ('1. Giới thiệu', text(r.intro)),
      ('2. Mục đích sử dụng', text(r.purpose)),
      ('3. Package sử dụng', _Code(f.packageName)),
      ('4. Cách cài đặt', _Code(r.install)),
      ('5. Quyền Android', list(r.permissions)),
      ('6. Class & method quan trọng', list(r.classes)),
      ('7. Nguyên lý hoạt động', text(r.principle)),
      ('8. Sơ đồ luồng xử lý', _Flow(steps: r.flow, color: f.colors.last)),
      (
        '9. Code mẫu (trích từ mã nguồn)',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final c in r.code) ...[
              Text(
                '${c.note} · ${c.file}',
                style: TextStyle(color: p.textSoft, fontSize: 12),
              ),
              const SizedBox(height: 6),
              _Code(c.code.trim()),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      ('10. Ưu điểm', list(r.pros)),
      ('11. Nhược điểm', list(r.cons)),
      ('12. Ứng dụng thực tế', list(r.applications)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Đề tài ${f.index} · ${f.title}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          FeatureHero(feature: f),
          const SizedBox(height: 16),
          for (final (title, body) in sections) ...[
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            body,
            const SizedBox(height: 18),
          ],
          const Text(
            '13. Chạy demo',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Mở ${f.title}',
            icon: Icons.play_arrow_rounded,
            colors: f.colors,
            onPressed: () => HomeScreen.openFeature(context, f),
          ),
          const SizedBox(height: 22),
          Text(
            '14. Câu hỏi vấn đáp (${r.questions.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final q in r.questions) _QATile(q),
        ],
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.code);
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          code,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            height: 1.5,
            color: Color(0xFFBBF7D0),
          ),
        ),
      ),
    );
  }
}

/// Sơ đồ luồng dạng các bước nối nhau bằng mũi tên.
class _Flow extends StatelessWidget {
  const _Flow({required this.steps, required this.color});
  final List<String> steps;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .1),
              border: Border.all(color: color.withValues(alpha: .45)),
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Text(
              '${i + 1}. ${steps[i]}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (i < steps.length - 1)
            Icon(Icons.arrow_downward_rounded, size: 18, color: color),
        ],
      ],
    );
  }
}

class _QATile extends StatelessWidget {
  const _QATile(this.qa);
  final QA qa;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        radius: Radii.md,
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(
              qa.q,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14.5,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(qa.a, style: const TextStyle(height: 1.5))],
          ),
        ),
      ),
    );
  }
}

/// Bảng so sánh Simple Barcode Scanner / Mobile Scanner / ML Kit Barcode.
class ComparisonScreen extends StatelessWidget {
  const ComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('So sánh 3 package quét mã')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          for (final row in comparisonRows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                radius: Radii.md,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row[0],
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 1; i < row.length; i++)
                      InfoRow(comparisonHeader[i], row[i], labelWidth: 150),
                  ],
                ),
              ),
            ),
          Text(
            'Kết luận: Simple Scanner nhanh gọn nhất; Mobile Scanner cân bằng '
            'nhất cho quét realtime (dùng cho nút Quét nhanh); ML Kit mạnh nhất '
            'khi phân tích ảnh có nhiều mã.',
            style: TextStyle(color: p.textSoft, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// Toàn bộ câu hỏi vấn đáp.
class QuestionsScreen extends StatelessWidget {
  const QuestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Câu hỏi vấn đáp')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          for (final r in reports) ...[
            SettingsGroup(
              'Đề tài ${r.featureIndex} · ${features[r.featureIndex - 1].title}',
            ),
            for (final q in r.questions) _QATile(q),
          ],
          const SettingsGroup('Kiến trúc · dữ liệu · kiểm thử'),
          for (final q in generalQuestions) _QATile(q),
        ],
      ),
    );
  }
}
