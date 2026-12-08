import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';

import '../models/feature.dart';
import '../models/scan_record.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/fade_animation.dart';
import 'result_screen.dart';

/// Tab "Trang chủ": lời chào, quét nhanh, thống kê, 5 đề tài, gần đây.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onSeeHistory});

  /// Chuyển sang tab Lịch sử (do HomeShell cung cấp).
  final VoidCallback? onSeeHistory;

  static void openFeature(BuildContext context, Feature f) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, _, _) => f.builder(context),
        transitionsBuilder: (_, anim, _, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween(begin: .97, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Chào buổi sáng';
    if (h < 14) return 'Chào buổi trưa';
    if (h < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          // ---------------------------------------------------------- Header
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
            sliver: SliverToBoxAdapter(
              child: FadeAnimation(
                0,
                offsetY: -30,
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_greeting()} 👋',
                            style: TextStyle(color: p.textSoft, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Scan Studio',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _ThemeToggle(),
                  ],
                ),
              ),
            ),
          ),
          // ------------------------------------------------------ Quét nhanh
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: FadeAnimation(
                0.25,
                offsetY: -30,
                _QuickScanBanner(
                  onTap: () => openFeature(context, features[2]),
                ),
              ),
            ),
          ),
          // -------------------------------------------------------- Thống kê
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: FadeIn(
                delay: const Duration(milliseconds: 350),
                child: ValueListenableBuilder<List<ScanRecord>>(
                  valueListenable: HistoryService.instance.records,
                  builder: (context, records, _) {
                    final now = DateTime.now();
                    final today = records
                        .where(
                          (r) =>
                              r.time.year == now.year &&
                              r.time.month == now.month &&
                              r.time.day == now.day,
                        )
                        .length;
                    final docs = records
                        .where((r) => r.source == features[4].title)
                        .length;
                    return Row(
                      children: [
                        _Stat(
                          value: records.length,
                          label: 'Tổng lượt quét',
                          icon: Icons.qr_code_2_rounded,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        _Stat(
                          value: today,
                          label: 'Hôm nay',
                          icon: Icons.today_rounded,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        _Stat(
                          value: docs,
                          label: 'Tài liệu',
                          icon: Icons.description_rounded,
                          color: AppColors.warning,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          // ---------------------------------------------------------- 5 đề tài
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 26, 20, 0),
            sliver: SliverToBoxAdapter(
              child: SectionTitle('Chủ đề 10 · 5 đề tài'),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemCount: features.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => FadeInUp(
                delay: Duration(milliseconds: 380 + 90 * i),
                duration: const Duration(milliseconds: 450),
                from: 30,
                child: _FeatureTile(
                  feature: features[i],
                  onTap: () => openFeature(context, features[i]),
                ),
              ),
            ),
          ),
          // ---------------------------------------------------------- Gần đây
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
            sliver: SliverToBoxAdapter(
              child: ValueListenableBuilder<List<ScanRecord>>(
                valueListenable: HistoryService.instance.records,
                builder: (context, records, _) {
                  if (records.isEmpty) return const SizedBox.shrink();
                  return FadeIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(
                          'Gần đây',
                          action: 'Xem tất cả',
                          onAction: onSeeHistory,
                        ),
                        for (final r in records.take(3)) HistoryTile(record: r),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút đổi nhanh Sáng ⇄ Tối ở góc trên trang chủ.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: context.p.surface,
        shape: BoxShape.circle,
        border: Border.all(color: context.p.border),
      ),
      child: IconButton(
        tooltip: dark
            ? 'Chuyển sang giao diện Sáng'
            : 'Chuyển sang giao diện Tối',
        onPressed: () => ThemeController.instance.set(
          dark ? ThemeMode.light : ThemeMode.dark,
        ),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => RotationTransition(
            turns: Tween(begin: .6, end: 1.0).animate(a),
            child: FadeTransition(opacity: a, child: c),
          ),
          child: Icon(
            dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            key: ValueKey(dark),
            color: dark ? const Color(0xFFFBBF24) : AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final int value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        radius: Radii.md,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text(
                v.round().toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.p.textSoft, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickScanBanner extends StatelessWidget {
  const _QuickScanBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF3D6BFF), Color(0xFF5B8CFF)];
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(Radii.xl),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: .35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(Radii.xl),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -18,
                top: -18,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .08),
                  ),
                ),
              ),
              Positioned(
                right: -16,
                bottom: -26,
                child: Icon(
                  Icons.qr_code_2_rounded,
                  size: 150,
                  color: Colors.white.withValues(alpha: .14),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'Mobile Scanner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Quét nhanh',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Đưa mã QR hoặc mã vạch vào khung hình\nđể nhận diện ngay.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .88),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            color: colors.first,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Mở máy quét',
                            style: TextStyle(
                              color: colors.first,
                              fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature, required this.onTap});
  final Feature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Hero(
            tag: 'feature-icon-${feature.index}',
            child: GradientIcon(
              icon: feature.icon,
              colors: feature.colors,
              size: 54,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ĐỀ TÀI ${feature.index}',
                  style: TextStyle(
                    color: feature.colors.last,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  feature.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  feature.shortDesc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textSoft,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: p.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Một dòng lịch sử — dùng ở trang chủ và tab Lịch sử.
class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.record});
  final ScanRecord record;

  static Color colorFor(String source) {
    for (final f in features) {
      if (f.title == source || f.packageName == source) return f.colors.last;
    }
    if (source == 'ML Kit') return AppColors.mlkit.last;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final t = record.time;
    String two(int v) => v.toString().padLeft(2, '0');
    final time =
        '${two(t.hour)}:${two(t.minute)} · ${two(t.day)}/${two(t.month)}';
    final color = colorFor(record.source);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        radius: Radii.md,
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        onTap: () => ResultScreen.open(context, record),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(record.icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.value.replaceAll('\n', ' '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${record.label} · ${record.source} · $time',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textSoft, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
