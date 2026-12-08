import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bản Web demo cho Đề tài 2: Simple Barcode Scanner.
///
/// Trên Web, package `simple_barcode_scanner` dùng thư viện JavaScript
/// html5-qrcode trong một iframe -> quét trực tiếp bằng webcam laptop,
/// không cần Google Play Services.
void main() => runApp(const SimpleScannerWebApp());

const _bg = Color.fromRGBO(1, 8, 24, 1);
const _surface = Color(0xFF0B1630);
const _border = Color(0xFF1F2E52);
const _textSecondary = Color(0xFF8A94A6);
const _colors = [Color(0xFF00C9A7), Color(0xFF00897B)];

class SimpleScannerWebApp extends StatelessWidget {
  const SimpleScannerWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simple Barcode Scanner • Web',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _colors.first,
          brightness: Brightness.dark,
          surface: _surface,
        ),
        scaffoldBackgroundColor: _bg,
        appBarTheme: const AppBarTheme(backgroundColor: _bg, elevation: 0),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<String> _results = [];
  StreamSubscription<String>? _sub;
  ScanType _scanType = ScanType.defaultMode;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  BarcodeAppBar get _appBar => const BarcodeAppBar(
        appBarTitle: 'Đưa mã vào trước webcam',
        centerTitle: false,
        enableBackButton: true,
        backButtonIcon: Icon(Icons.arrow_back_rounded),
      );

  Future<void> _scanOnce() async {
    final res = await SimpleBarcodeScanner.scanBarcode(
      context,
      barcodeAppBar: _appBar,
      scanType: _scanType,
      cancelButtonText: 'Huỷ',
    );
    if (!mounted) return;
    if (res == null || res == '-1' || res.isEmpty) {
      _toast('Đã huỷ quét');
      return;
    }
    setState(() => _results.insert(0, res));
    _showResult(res);
  }

  void _toast(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  void _showResult(String value) {
    final isUrl = value.startsWith('http://') || value.startsWith('https://');
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZoomIn(
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: _colors),
                ),
                child: Icon(
                  isUrl ? Icons.link_rounded : Icons.qr_code_2_rounded,
                  size: 42,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Kết quả',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            SelectableText(value,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                      Navigator.pop(context);
                      _toast('Đã sao chép');
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Sao chép'),
                  ),
                ),
                if (isUrl) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => launchUrl(Uri.parse(value)),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Mở liên kết'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 20),
              FadeInDown(
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: _colors),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded,
                          color: Colors.white, size: 34),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Đề tài 2 • Bản Web',
                              style: TextStyle(
                                  color: Color(0xFF00C9A7),
                                  fontWeight: FontWeight.w600)),
                          Text('Simple Barcode Scanner',
                              style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800)),
                          Text('package: simple_barcode_scanner',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontFamily: 'monospace',
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FadeInUp(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Loại mã',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      SegmentedButton<ScanType>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                              value: ScanType.defaultMode,
                              label: Text('Tất cả')),
                          ButtonSegment(value: ScanType.qr, label: Text('QR')),
                          ButtonSegment(
                              value: ScanType.barcode, label: Text('Barcode')),
                        ],
                        selected: {_scanType},
                        onSelectionChanged: (s) =>
                            setState(() => _scanType = s.first),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Trên Web, package dùng html5-qrcode (JavaScript) để đọc '
                        'webcam — không cần Google Play Services.',
                        style: TextStyle(color: _textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FadeInUp(
                delay: const Duration(milliseconds: 150),
                child: SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _colors.first,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: _scanOnce,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Quét bằng webcam',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              if (_results.isNotEmpty) ...[
                Text('Lịch sử (${_results.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                for (final r in _results)
                  FadeInLeft(
                    duration: const Duration(milliseconds: 350),
                    child: Card(
                      color: _surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: _border),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.qr_code_rounded,
                            color: _colors.first),
                        title: Text(r,
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () => _showResult(r),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
