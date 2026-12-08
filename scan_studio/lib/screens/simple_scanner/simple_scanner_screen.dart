import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/screens/home/home_screen.dart';
import 'package:scan_studio/screens/result/result_screen.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/platform_service.dart';
import 'package:scan_studio/widgets/common.dart';

/// Đề tài 2: Simple Barcode Scanner (package `simple_barcode_scanner`).
///
/// - Quét 1 lần: `SimpleBarcodeScanner.scanBarcode()` trả về `String?`
///   ("-1" khi huỷ).
/// - Quét liên tục: `SimpleBarcodeScanner.streamBarcode()` trả về
///   `Stream<String>`; lắng nghe bằng `listen(onData, onError, onDone)`.
///
/// Package chỉ trả về CHUỖI kết quả, không trả về loại mã → lịch sử ghi
/// định dạng là "KHÔNG RÕ" thay vì đoán.
class SimpleScannerScreen extends StatefulWidget {
  const SimpleScannerScreen({super.key});

  @override
  State<SimpleScannerScreen> createState() => _SimpleScannerScreenState();
}

class _SimpleScannerScreenState extends State<SimpleScannerScreen>
    with RouteAware, WidgetsBindingObserver {
  final feature = features[1];

  ScanType _scanType = ScanType.defaultMode;
  CameraFace _cameraFace = CameraFace.back;

  /// Đang có một màn hình quét mở → không cho mở thêm phiên thứ hai.
  bool _sessionOpen = false;
  StreamSubscription<String>? _streamSub;
  final List<String> _streamResults = [];

  PlayServicesStatus? _play;

  static const _cancel = '-1';
  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PlatformService.playServices().then((s) {
      if (mounted) setState(() => _play = s);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    _route = route;
    if (route is PageRoute) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    routeObserver.unsubscribe(this);
    _streamSub?.cancel();
    super.dispose();
  }

  /// Màn hình quét (route phía trên) vừa đóng — bằng nút Huỷ/Xong hay nút
  /// Back hệ thống đều vào đây. Kết thúc phiên và huỷ lắng nghe stream.
  @override
  void didPopNext() => _endSession();

  /// Màn hình quét native là một Activity riêng: khi nó đóng, app Flutter
  /// "resumed". Ở chế độ liên tục, nếu người dùng bấm Back hệ thống (không
  /// bấm "Xong"), package KHÔNG đóng trang chờ (vòng xoay) của nó → tự đóng
  /// giúp để người dùng không phải bấm Back lần hai.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _streamSub == null) return;
    // Chờ một chút: nếu đóng bằng nút "Xong", package tự đóng trang qua
    // sự kiện "-1" (onDone → _endSession) và ta không cần làm gì.
    Future.delayed(const Duration(milliseconds: 600), () {
      final route = _route;
      if (!mounted || _streamSub == null || route == null) return;
      if (!route.isCurrent) {
        Navigator.of(context).popUntil((r) => r == route);
      }
      _endSession();
    });
  }

  void _endSession() {
    _streamSub?.cancel();
    _streamSub = null;
    if (mounted && _sessionOpen) setState(() => _sessionOpen = false);
  }

  BarcodeAppBar get _appBar => const BarcodeAppBar(
    appBarTitle: 'Simple Barcode Scanner',
    centerTitle: false,
    enableBackButton: true,
    backButtonIcon: Icon(Icons.arrow_back_rounded),
  );

  /// Lưu 1 kết quả hợp lệ (bỏ qua huỷ và chuỗi rỗng).
  Future<ScanRecord?> _save(String? res) async {
    if (res == null || res == _cancel || res.trim().isEmpty) return null;
    return AppServices.instance.history.add(
      ScanRecord(
        value: res,
        format: ScanRecord.unknownFormat,
        source: ScanSource.simple,
      ),
    );
  }

  /// Quét 1 lần: mở màn hình quét, chờ chuỗi kết quả.
  Future<void> _scanOnce() async {
    if (_sessionOpen) return;
    setState(() => _sessionOpen = true);
    try {
      final res = await SimpleBarcodeScanner.scanBarcode(
        context,
        barcodeAppBar: _appBar,
        lineColor: '#0D9488',
        cancelButtonText: 'Huỷ',
        isShowFlashIcon: true,
        scanType: _scanType,
        cameraFace: _cameraFace,
        delayMillis: 500,
      );
      if (!mounted) return;
      final saved = await _save(res);
      if (!mounted) return;
      if (saved == null) {
        showMessage(context, 'Đã huỷ quét — không lưu gì vào lịch sử');
      } else {
        await ResultScreen.open(context, saved, colors: feature.colors);
      }
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _sessionOpen = false);
    }
  }

  /// Quét liên tục: mỗi mã quét được là một sự kiện trên Stream.
  void _scanStream() {
    if (_sessionOpen) return;
    setState(() => _sessionOpen = true);
    final stream = SimpleBarcodeScanner.streamBarcode(
      context,
      barcodeAppBar: _appBar,
      lineColor: '#0D9488',
      cancelButtonText: 'Xong',
      isShowFlashIcon: true,
      scanType: _scanType,
      cameraFace: _cameraFace,
      delayMillis: 1500,
    );
    _streamSub = stream.listen(
      (code) async {
        if (code.trim().isEmpty || code == _cancel) return;
        // Cùng mã liên tiếp (camera vẫn chĩa vào 1 mã) → bỏ qua.
        if (_streamResults.isNotEmpty && _streamResults.first == code) return;
        if (mounted) setState(() => _streamResults.insert(0, code));
        await _save(code);
      },
      onError: (Object e) {
        if (mounted) showMessage(context, describeError(e));
      },
      onDone: _endSession,
      cancelOnError: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final play = _play;
    final unavailable =
        play != null && play.checked && !play.canDownloadModules;
    return FeatureScaffold(
      feature: feature,
      bottom: Row(
        children: [
          Expanded(
            child: SecondaryButton(
              label: 'Liên tục',
              icon: Icons.all_inclusive_rounded,
              onPressed: _sessionOpen ? null : _scanStream,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: 'Quét 1 lần',
              icon: Icons.qr_code_scanner_rounded,
              colors: feature.colors,
              loading: _sessionOpen,
              onPressed: _scanOnce,
            ),
          ),
        ],
      ),
      children: [
        FadeInUp(
          duration: const Duration(milliseconds: 400),
          from: 20,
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
                const SizedBox(height: 10),
                Text(
                  'Nút đèn flash nằm trên màn hình quét của package.',
                  style: TextStyle(color: context.p.textMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _engineStatus(unavailable),
        const SizedBox(height: 20),
        if (_streamResults.isNotEmpty) ...[
          SectionTitle(
            'Kết quả quét liên tục (${_streamResults.length})',
            action: 'Xoá danh sách',
            onAction: () => setState(_streamResults.clear),
          ),
          for (final code in _streamResults)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                radius: Radii.md,
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                child: Row(
                  children: [
                    Icon(
                      ContentParser.detect(code).icon,
                      color: feature.colors.last,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ContentParser.preview(code),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sao chép',
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      onPressed: () => copyToClipboard(context, code),
                    ),
                    IconButton(
                      tooltip: 'Chia sẻ',
                      icon: const Icon(Icons.share_rounded, size: 20),
                      onPressed: () =>
                          SharePlus.instance.share(ShareParams(text: code)),
                    ),
                  ],
                ),
              ),
            ),
        ] else
          const InfoNote(
            text:
                'Chỉ với 1 hàm SimpleBarcodeScanner.scanBarcode() là có ngay '
                'màn hình quét hoàn chỉnh; kết quả trả về dạng String.',
          ),
      ],
    );
  }

  /// Thẻ tình trạng engine native của package trên thiết bị hiện tại.
  Widget _engineStatus(bool unavailable) {
    final play = _play;
    if (play == null) {
      return const InfoNote(text: 'Đang kiểm tra Google Play Services...');
    }
    if (!play.checked) {
      return InfoNote(
        text: 'Không kiểm tra được Play Services: ${play.detail}',
      );
    }
    if (!unavailable) {
      return const InfoNote(
        icon: Icons.verified_rounded,
        text:
            'Thiết bị có Google Play Services và Play Store — package tải '
            'được module nhận diện mã.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoNote(
          warning: true,
          text:
              'Thiết bị này ${play.hasPlayStore ? 'có' : 'KHÔNG có'} Play Store'
              '${play.servicesAvailable ? '' : ' và Play Services chưa sẵn sàng'}. '
              'Trên Android, simple_barcode_scanner dùng module Google Mobile '
              'Vision tải qua Play Services nên có thể mở camera nhưng KHÔNG '
              'nhận diện được mã. Hãy demo trên điện thoại thật có Play Store, '
              'hoặc bản Web (thư mục simple_scanner_web) bằng webcam.',
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Dùng thử Mobile Scanner (engine khác)',
          icon: Icons.swap_horiz_rounded,
          onPressed: () => HomeScreen.openFeature(context, features[2]),
        ),
      ],
    );
  }
}
