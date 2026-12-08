import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/feature.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// Khung chính sau Splash/Onboarding: 3 tab Trang chủ / Lịch sử / Cài đặt.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    // Nút Back ở tab Lịch sử/Cài đặt -> quay về Trang chủ thay vì thoát app.
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => HomeScreen(onSeeHistory: () => _go(1)),
                1 => const HistoryScreen(),
                _ => const SettingsScreen(),
              },
            ),
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.p.border)),
            ),
            child: ValueListenableBuilder(
              valueListenable: HistoryService.instance.records,
              builder: (context, records, _) => NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: _go,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Trang chủ',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      backgroundColor: AppColors.primary,
                      textColor: Colors.white,
                      isLabelVisible: records.isNotEmpty,
                      label: Text('${records.length}'),
                      child: const Icon(Icons.history_outlined),
                    ),
                    selectedIcon: const Icon(Icons.history_rounded),
                    label: 'Lịch sử',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: 'Cài đặt',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tab "Cài đặt": giao diện, giới thiệu đồ án, nguồn UI, tiện ích.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _replayOnboarding(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', false);
    if (!context.mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute(const OnboardingScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          // --------------------------------------------------- Giao diện
          const _Group('Giao diện'),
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
                          label: Text('Tự động'),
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

          // --------------------------------------------------- Đồ án
          const _Group('Đồ án'),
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
                            'Scan Studio',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Lập trình thiết bị di động · HUTECH',
                            style: TextStyle(color: p.textSoft, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Chủ đề 10: Quét mã / Camera',
                  style: TextStyle(
                    color: p.textSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                for (final f in features)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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

          // --------------------------------------------------- Nguồn UI
          const _Group('Nguồn giao diện & animation'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.water_rounded),
                  title: const Text('Flutter-Splash-Screen-Animation'),
                  subtitle: const Text('afgprogrammer · Apache-2.0'),
                  trailing: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success.withValues(alpha: .9),
                  ),
                ),
                Divider(indent: 16, endIndent: 16, color: p.border),
                ListTile(
                  leading: const Icon(Icons.view_carousel_rounded),
                  title: const Text('Flutter-App-Intro-With-Indicator'),
                  subtitle: const Text('afgprogrammer · Apache-2.0'),
                  trailing: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success.withValues(alpha: .9),
                  ),
                ),
                Divider(indent: 16, endIndent: 16, color: p.border),
                const ListTile(
                  leading: Icon(Icons.font_download_rounded),
                  title: Text('Font Be Vietnam Pro'),
                  subtitle: Text('Google Fonts · SIL Open Font License'),
                ),
              ],
            ),
          ),

          // --------------------------------------------------- Tiện ích
          const _Group('Tiện ích'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.replay_rounded),
                  title: const Text('Xem lại màn hình giới thiệu'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _replayOnboarding(context),
                ),
                Divider(indent: 16, endIndent: 16, color: p.border),
                ListTile(
                  leading: const Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Xoá lịch sử quét',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  onTap: () => HistoryScreen.confirmClear(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Scan Studio · phiên bản 1.0.0',
              style: TextStyle(color: p.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: context.p.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: .8,
        ),
      ),
    );
  }
}
