import 'package:flutter/material.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/services/diagnostics_service.dart';
import 'package:scan_studio/widgets/common.dart';

/// Màn hình "Kiểm tra khả năng demo": chạy lần lượt các bước kiểm tra
/// thật trên thiết bị trước khi thuyết trình.
class DemoCheckScreen extends StatefulWidget {
  const DemoCheckScreen({super.key, this.autoRun = true});

  /// Test widget có thể tắt tự chạy (vì cần plugin native).
  final bool autoRun;

  @override
  State<DemoCheckScreen> createState() => _DemoCheckScreenState();
}

class _DemoCheckScreenState extends State<DemoCheckScreen> {
  final _checks = DiagnosticsService.checks();
  late final List<CheckResult> _results = List.filled(
    _checks.length,
    const CheckResult(CheckStatus.pending, 'Chưa chạy'),
  );
  bool _running = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoRun) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runAll());
    }
  }

  /// Chạy TUẦN TỰ từng mục (không chạy song song engine chiếm camera).
  Future<void> _runAll() async {
    if (_running) return;
    setState(() => _running = true);
    for (var i = 0; i < _checks.length; i++) {
      if (!mounted) return;
      setState(
        () => _results[i] = const CheckResult(
          CheckStatus.running,
          'Đang kiểm tra...',
        ),
      );
      CheckResult r;
      try {
        r = await _checks[i].run().timeout(const Duration(seconds: 20));
      } catch (e) {
        r = CheckResult(CheckStatus.failed, 'Lỗi: $e');
      }
      if (!mounted) return;
      setState(() => _results[i] = r);
    }
    if (mounted) setState(() => _running = false);
  }

  int _count(CheckStatus s) => _results.where((r) => r.status == s).length;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kiểm tra khả năng demo'),
        actions: [
          IconButton(
            tooltip: 'Chạy lại',
            onPressed: _running ? null : _runAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                _Count(_count(CheckStatus.passed), 'Đạt', AppColors.success),
                _Count(_count(CheckStatus.warning), 'Lưu ý', AppColors.warning),
                _Count(_count(CheckStatus.failed), 'Lỗi', AppColors.danger),
                _Count(_count(CheckStatus.notChecked), 'Chưa KT', p.textSoft),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '"Chưa KT" = mục cần mở camera/giao diện của package nên không tự '
            'kiểm tra được; app không bao giờ ghi "Đạt" cho mục chưa thực sự chạy.',
            style: TextStyle(color: p.textMuted, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _checks.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                radius: Radii.md,
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusIcon(_results[i].status),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _checks[i].title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _results[i].detail,
                            style: TextStyle(
                              color: p.textSoft,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.n, this.label, this.color);
  final int n;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$n',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: context.p.textSoft, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon(this.status);
  final CheckStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == CheckStatus.running) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }
    final (icon, color) = switch (status) {
      CheckStatus.passed => (Icons.check_circle_rounded, AppColors.success),
      CheckStatus.warning => (Icons.warning_amber_rounded, AppColors.warning),
      CheckStatus.failed => (Icons.cancel_rounded, AppColors.danger),
      CheckStatus.notChecked => (
        Icons.help_outline_rounded,
        context.p.textSoft,
      ),
      _ => (Icons.radio_button_unchecked_rounded, context.p.textMuted),
    };
    return Icon(icon, color: color, size: 24);
  }
}
