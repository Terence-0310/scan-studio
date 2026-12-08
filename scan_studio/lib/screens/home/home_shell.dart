import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/screens/documents/documents_screen.dart';
import 'package:scan_studio/screens/history/history_screen.dart';
import 'package:scan_studio/screens/home/home_screen.dart';
import 'package:scan_studio/screens/settings/settings_screen.dart';
import 'package:scan_studio/services/app_services.dart';

/// Khung chính sau Splash/Onboarding: 4 tab
/// Trang chủ / Lịch sử / Tài liệu / Cài đặt.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final services = AppServices.instance;
    // Nút Back ở tab khác → quay về Trang chủ thay vì thoát app.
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
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => HomeScreen(
                  onSeeHistory: () => _go(1),
                  onSeeDocuments: () => _go(2),
                ),
                1 => const HistoryScreen(),
                2 => const DocumentsScreen(),
                _ => const SettingsScreen(),
              },
            ),
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.p.border)),
            ),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                services.history.records,
                services.documents.documents,
              ]),
              builder: (context, _) {
                final scans = services.history.records.value.length;
                final docs = services.documents.documents.value.length;
                return NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: _go,
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Trang chủ',
                    ),
                    NavigationDestination(
                      icon: _badge(scans, Icons.history_outlined),
                      selectedIcon: const Icon(Icons.history_rounded),
                      label: 'Lịch sử',
                    ),
                    NavigationDestination(
                      icon: _badge(docs, Icons.folder_outlined),
                      selectedIcon: const Icon(Icons.folder_rounded),
                      label: 'Tài liệu',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: 'Cài đặt',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(int count, IconData icon) => Badge(
    backgroundColor: AppColors.primary,
    textColor: Colors.white,
    isLabelVisible: count > 0,
    label: Text(count > 99 ? '99+' : '$count'),
    child: Icon(icon),
  );
}
