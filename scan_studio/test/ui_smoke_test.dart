import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/screens/document_scanner_screen.dart';
import 'package:scan_studio/screens/history_screen.dart';
import 'package:scan_studio/screens/home_shell.dart';
import 'package:scan_studio/screens/mlkit_scanner_screen.dart';
import 'package:scan_studio/screens/onboarding_screen.dart';
import 'package:scan_studio/screens/result_screen.dart';
import 'package:scan_studio/screens/simple_scanner_screen.dart';
import 'package:scan_studio/services/history_service.dart';
import 'package:scan_studio/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kiểm tra mọi màn hình (không cần camera) dựng được mà không tràn layout,
/// ở cả theme Sáng/Tối và 2 kích thước màn hình.
void main() {
  const sizes = {
    'Pixel 411x891': Size(411, 891),
    'Nhỏ 360x640': Size(360, 640),
  };

  final screens = <String, Widget Function()>{
    'HomeShell': () => const HomeShell(),
    'Settings': () => const SettingsScreen(),
    'History': () => const HistoryScreen(),
    'Onboarding': () => const OnboardingScreen(),
    'Result URL': () => ResultScreen(
      record: ScanRecord(
        value: 'https://www.hutech.edu.vn',
        format: 'QR_CODE',
        source: 'Mobile Scanner',
      ),
    ),
    'Result Wi-Fi': () => ResultScreen(
      record: ScanRecord(
        value: 'WIFI:T:WPA;S:HUTECH_Guest;P:hutech2026;;',
        format: 'QR_CODE',
        source: 'ML Kit',
      ),
    ),
    'Simple scanner': () => const SimpleScannerScreen(),
    'ML Kit': () => const MlKitScannerScreen(),
    'Document': () => const DocumentScannerScreen(),
  };

  setUpAll(() async {
    // Nạp font thật để đo layout chính xác (mặc định test dùng font Ahem).
    final loader = FontLoader(AppTheme.font);
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      final bytes = File('assets/fonts/BeVietnamPro-$w.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HistoryService.instance.load();
    await HistoryService.instance.clear();
    for (final v in [
      'https://www.hutech.edu.vn',
      'WIFI:T:WPA;S:HUTECH_Guest;P:hutech2026;;',
      '8935000000014',
      'Một đoạn văn bản rất dài để kiểm tra việc cắt chữ trong danh sách lịch sử quét',
    ]) {
      await HistoryService.instance.add(
        ScanRecord(value: v, format: 'QR_CODE', source: 'Mobile Scanner'),
      );
    }
  });

  for (final dark in [false, true]) {
    for (final size in sizes.entries) {
      for (final s in screens.entries) {
        testWidgets('${s.key} · ${dark ? 'Tối' : 'Sáng'} · ${size.key}', (
          tester,
        ) async {
          tester.view.physicalSize = size.value * 3;
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final orig = FlutterError.onError;
          FlutterError.onError = (d) {
            // ignore: avoid_print
            if (const bool.fromEnvironment('VERBOSE')) print(d.toString());
            orig?.call(d);
          };
          addTearDown(() => FlutterError.onError = orig);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: s.value(),
            ),
          );
          await tester.pump(const Duration(seconds: 3));
          expect(tester.takeException(), isNull);

          // Cuộn tới cuối để dựng hết các phần tử.
          final scrollables = find.byType(Scrollable);
          if (scrollables.evaluate().isNotEmpty) {
            await tester.drag(scrollables.first, const Offset(0, -3000));
            await tester.pump(const Duration(seconds: 2));
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }

  testWidgets('HomeShell: chuyển tab + đổi theme', (tester) async {
    tester.view.physicalSize = const Size(411, 891) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.instance.mode,
        builder: (_, mode, _) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Scan Studio'), findsWidgets);

    await tester.tap(find.byTooltip('Chuyển sang giao diện Tối'));
    await tester.pump(const Duration(seconds: 1));
    expect(ThemeController.instance.mode.value, ThemeMode.dark);

    await tester.tap(find.text('Lịch sử').last);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Lịch sử quét'), findsOneWidget);
    expect(find.text('HÔM NAY'), findsOneWidget);

    await tester.tap(find.text('Cài đặt').last);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Sáng'));
    await tester.pump(const Duration(seconds: 1));
    expect(ThemeController.instance.mode.value, ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  test('Lịch sử: quét lại cùng mã trong 1 phút không tạo bản trùng', () async {
    await HistoryService.instance.clear();
    final r = ScanRecord(value: 'abc', format: 'QR_CODE', source: 'ML Kit');
    await HistoryService.instance.add(r);
    await HistoryService.instance.add(
      ScanRecord(value: 'abc', format: 'QR_CODE', source: 'ML Kit'),
    );
    await HistoryService.instance.add(
      ScanRecord(value: 'abc', format: 'QR_CODE', source: 'Mobile Scanner'),
    );
    expect(HistoryService.instance.records.value.length, 2);
  });

  testWidgets('HomeShell: nút Back ở tab khác quay về Trang chủ', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 891) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomeShell()),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Cài đặt').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('GIAO DIỆN'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('GIAO DIỆN'), findsNothing);
    expect(find.text('Chủ đề 10 · 5 đề tài'), findsOneWidget);
  });
}
