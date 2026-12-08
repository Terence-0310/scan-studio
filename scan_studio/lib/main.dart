import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/screens/intro/splash_screen.dart';
import 'package:scan_studio/services/app_services.dart';

/// Điểm bắt đầu của ứng dụng.
///
/// 1. Khởi tạo binding (bắt buộc trước khi gọi plugin).
/// 2. Mở database SQLite + chuyển lịch sử bản 1.0 (nếu có).
/// 3. Nạp lựa chọn giao diện Sáng/Tối.
/// 4. Chạy app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  Object? startupError;
  try {
    await Future.wait([AppServices.init(), ThemeController.instance.load()]);
  } catch (e) {
    startupError = e;
  }
  runApp(ScanStudioApp(startupError: startupError));
}

class ScanStudioApp extends StatelessWidget {
  const ScanStudioApp({super.key, this.startupError, this.home});

  /// Lỗi khi khởi tạo database (hiếm gặp: bộ nhớ đầy, file hỏng...).
  final Object? startupError;

  /// Cho phép test thay màn hình đầu tiên.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        themeAnimationDuration: const Duration(milliseconds: 300),
        navigatorObservers: [routeObserver],
        home: startupError != null
            ? _StartupErrorScreen(error: startupError!)
            : home ?? const SplashScreen(),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.storage_rounded,
                size: 64,
                color: AppColors.danger,
              ),
              const SizedBox(height: 16),
              const Text(
                'Không mở được dữ liệu ứng dụng',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'Hãy kiểm tra bộ nhớ trống của thiết bị rồi mở lại ứng dụng.\n'
                'Chi tiết: ${error.runtimeType}',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
