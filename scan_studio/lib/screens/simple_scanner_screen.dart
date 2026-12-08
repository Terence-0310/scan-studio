import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';

import '../models/feature.dart';
import '../models/scan_record.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

/// Đề tài 2: Simple Barcode Scanner (package `simple_barcode_scanner`).
class SimpleScannerScreen extends StatefulWidget {
  const SimpleScannerScreen({super.key});

  @override
  State<SimpleScannerScreen> createState() => _SimpleScannerScreenState();
}

class _SimpleScannerScreenState extends State<SimpleScannerScreen> {
  final feature = features[1];

  ScanType _scanType = ScanType.defaultMode;
  CameraFace _cameraFace = CameraFace.back;
  final List<String> _streamResults = [];
  StreamSubscription<String>? _streamSub;

  @override
  void dispose() {
    _streamSub?.cancel();
    super.dispose();
  }

  static const _cancel = '-1';

  BarcodeAppBar get _appBar => const BarcodeAppBar(
    appBarTitle: 'Simple Barcode Scanner',
    centerTitle: false,
    enableBackButton: true,
    backButtonIcon: Icon(Icons.arrow_back_rounded),
  );

  /// Quét 1 lần: mở màn hình quét, trả về chuỗi kết quả.
  Future<void> _scanOnce() async {
    final res = await SimpleBarcodeScanner.scanBarcode(
      context,
      barcodeAppBar: _appBar,
      lineColor: '#00C9A7',
      cancelButtonText: 'Huỷ',
      isShowFlashIcon: true,
      scanType: _scanType,
      cameraFace: _cameraFace,
      delayMillis: 500,
    );
    if (!mounted) return;
    if (res == null || res == _cancel || res.isEmpty) {
      showMessage(context, 'Đã huỷ quét');
      return;
    }
    final record = ScanRecord(
      value: res,
      format: _scanType == ScanType.qr ? 'QR_CODE' : 'BARCODE',
      source: feature.title,
    );
    await HistoryService.instance.add(record);
    if (mounted) ResultScreen.open(context, record, colors: feature.colors);
  }

  /// Quét liên tục: mỗi mã quét được sẽ đẩy vào stream.
  void _scanStream() {
    _streamSub?.cancel();
    _streamSub =
        SimpleBarcodeScanner.streamBarcode(
          context,
          barcodeAppBar: _appBar,
          lineColor: '#00C9A7',
          cancelButtonText: 'Xong',
          isShowFlashIcon: true,
          scanType: _scanType,
          cameraFace: _cameraFace,
          delayMillis: 1500,
        ).listen((code) {
          if (code.isEmpty || code == _cancel) return;
          if (_streamResults.isNotEmpty && _streamResults.first == code) return;
          setState(() => _streamResults.insert(0, code));
          HistoryService.instance.add(
            ScanRecord(value: code, format: 'STREAM', source: feature.title),
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      feature: feature,
      bottom: Row(
        children: [
          Expanded(
            child: SecondaryButton(
              label: 'Liên tục',
              icon: Icons.all_inclusive_rounded,
              onPressed: _scanStream,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: 'Quét 1 lần',
              icon: Icons.qr_code_scanner_rounded,
              colors: feature.colors,
              onPressed: _scanOnce,
            ),
          ),
        ],
      ),
      children: [
        FadeInUp(
          duration: const Duration(milliseconds: 450),
          from: 24,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('Loại mã cần quét'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ScanType>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ScanType.defaultMode,
                        label: Text('Tất cả'),
                      ),
                      ButtonSegment(value: ScanType.qr, label: Text('QR')),
                      ButtonSegment(
                        value: ScanType.barcode,
                        label: Text('Barcode'),
                      ),
                    ],
                    selected: {_scanType},
                    onSelectionChanged: (s) =>
                        setState(() => _scanType = s.first),
                  ),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Camera'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<CameraFace>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: CameraFace.back,
                        icon: Icon(Icons.camera_rear_rounded, size: 18),
                        label: Text('Sau'),
                      ),
                      ButtonSegment(
                        value: CameraFace.front,
                        icon: Icon(Icons.camera_front_rounded, size: 18),
                        label: Text('Trước'),
                      ),
                    ],
                    selected: {_cameraFace},
                    onSelectionChanged: (s) =>
                        setState(() => _cameraFace = s.first),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeInUp(
          delay: const Duration(milliseconds: 120),
          duration: const Duration(milliseconds: 450),
          from: 24,
          child: const InfoNote(
            warning: true,
            text:
                'Trên Android, package này dùng Google Mobile Vision (module tải '
                'qua Google Play Services). Emulator "Google APIs" không có Play '
                'Store nên không tải được module và không nhận diện được mã. Hãy '
                'demo trên điện thoại thật, hoặc chạy bản Web '
                '(simple_scanner_web) bằng webcam laptop.',
          ),
        ),
        const SizedBox(height: 20),
        if (_streamResults.isNotEmpty) ...[
          SectionTitle(
            'Kết quả liên tục (${_streamResults.length})',
            action: 'Xoá',
            onAction: () => setState(_streamResults.clear),
          ),
          for (final code in _streamResults)
            FadeInLeft(
              duration: const Duration(milliseconds: 350),
              from: 20,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  radius: Radii.md,
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  onTap: () => ResultScreen.open(
                    context,
                    ScanRecord(
                      value: code,
                      format: 'STREAM',
                      source: feature.title,
                    ),
                    colors: feature.colors,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ContentTypeX.detect(code).icon,
                        color: feature.colors.last,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          code,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        onPressed: () => copyToClipboard(context, code),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ] else
          FadeIn(
            delay: const Duration(milliseconds: 250),
            child: const InfoNote(
              text:
                  'Chỉ với 1 hàm SimpleBarcodeScanner.scanBarcode() là có ngay '
                  'màn hình quét hoàn chỉnh; kết quả trả về dạng String.',
            ),
          ),
      ],
    );
  }
}
