import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/feature.dart';
import 'package:scan_studio/screens/camera/capture_gallery.dart';
import 'package:scan_studio/widgets/common.dart';

/// Đề tài 1: Camera (package `camera`).
///
/// Vòng đời CameraController:
/// `availableCameras()` → tạo `CameraController` → `initialize()` →
/// hiển thị `CameraPreview` → `takePicture()` / `startVideoRecording()` →
/// `dispose()` khi rời màn hình hoặc app xuống nền.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final feature = features[0];

  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _cameraIndex = 0;
  String? _error;

  /// Chuỗi Future dùng làm "khoá": mọi lần khởi tạo/huỷ camera xếp hàng
  /// chạy lần lượt, tránh 2 controller cùng mở camera một lúc
  /// (vd. người dùng bấm đổi camera liên tục).
  Future<void> _cameraLock = Future.value();
  bool _disposed = false;

  /// Đang khởi tạo camera (có thể đang hiện hộp thoại xin quyền).
  /// Hộp thoại quyền làm app chuyển "inactive → resumed"; trong lúc này
  /// KHÔNG được nhả/khởi tạo lại camera, nếu không sẽ hỏi quyền lặp vô hạn.
  bool _starting = false;

  bool _videoMode = false;

  /// Ghi âm khi quay video (chỉ xin quyền micro khi thật sự cần).
  bool _withAudio = true;
  bool _recording = false;
  Duration _recordTime = Duration.zero;
  Timer? _recordTimer;

  /// Hẹn giờ chụp: 0 = tắt, 3 hoặc 10 giây.
  int _timerSeconds = 0;
  int _countdown = 0;
  Timer? _countdownTimer;
  Completer<void>? _countdownDone;

  /// Đang chụp / đếm ngược → chặn bấm nút chụp liên tục.
  bool _shooting = false;

  FlashMode _flash = FlashMode.off;
  bool _flashSupported = true;
  double _minZoom = 1, _maxZoom = 1, _zoom = 1;
  double _baseZoom = 1;

  /// Vị trí vòng lấy nét (toạ độ trên màn hình).
  Offset? _focusPoint;

  final List<Capture> _captures = [];

  late final AnimationController _shutterFlash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    setState(() => _error = null);
    try {
      _cameras = await availableCameras();
      if (!mounted) return;
      if (_cameras.isEmpty) {
        setState(() => _error = 'Không tìm thấy camera trên thiết bị này.');
        return;
      }
      final back = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _cameraIndex = back >= 0 ? back : 0;
      await _restartCamera();
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = _describe(e));
    }
  }

  String _describe(CameraException e) => switch (e.code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' =>
      'Ứng dụng chưa được cấp quyền Camera.\n'
          'Vào Cài đặt > Ứng dụng > Scan Studio > Quyền để cấp quyền.',
    'AudioAccessDenied' ||
    'AudioAccessDeniedWithoutPrompt' ||
    'AudioAccessRestricted' =>
      'Chưa cấp quyền Micro nên không ghi âm được.\n'
          'Đã chuyển sang quay video không tiếng.',
    'cameraNotFound' => 'Không tìm thấy camera.',
    _ => 'Lỗi camera: ${e.description ?? e.code}',
  };

  bool _isAudioError(CameraException e) => e.code.startsWith('AudioAccess');

  /// Huỷ controller cũ rồi tạo controller mới cho camera hiện tại.
  /// Được xếp hàng qua [_cameraLock] để không bao giờ chạy chồng nhau.
  Future<void> _restartCamera() {
    final next = _cameraLock.then((_) => _startCamera());
    _cameraLock = next.catchError((_) {});
    return next;
  }

  Future<void> _startCamera() async {
    _starting = true;
    try {
      await _createController();
    } finally {
      _starting = false;
    }
    // Người dùng đã đưa app xuống nền trong lúc khởi tạo → nhả camera,
    // khi quay lại (resumed) sẽ khởi tạo lại.
    final s = WidgetsBinding.instance.lifecycleState;
    if (_controller != null &&
        (s == AppLifecycleState.paused || s == AppLifecycleState.hidden)) {
      _releaseCamera();
    }
  }

  Future<void> _createController() async {
    final old = _controller;
    _controller = null;
    if (mounted) setState(() {});
    await old?.dispose();
    if (_disposed || _cameras.isEmpty) return;

    // Chỉ bật micro ở chế độ VIDEO có ghi âm → chụp ảnh không cần quyền Micro.
    // Tự xin quyền trước: bị từ chối thì quay video không tiếng, không bao
    // giờ tạo controller có audio khi chưa được cấp quyền.
    var audio = _videoMode && _withAudio;
    if (audio) {
      final status = await Permission.microphone.request();
      if (_disposed || !mounted) return;
      if (!status.isGranted) {
        audio = false;
        setState(() => _withAudio = false);
        showMessage(
          context,
          'Chưa cấp quyền Micro nên không ghi âm được.\n'
          'Đã chuyển sang quay video không tiếng.',
        );
      }
    }

    final controller = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.high,
      enableAudio: audio,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = (await controller.getMaxZoomLevel()).clamp(1, 8).toDouble();
      _zoom = _minZoom;
      try {
        await controller.setFlashMode(_flash);
        _flashSupported = true;
      } on CameraException {
        _flash = FlashMode.off;
        _flashSupported = false;
      }
      // Người dùng đã thoát trong lúc đang khởi tạo → giải phóng ngay.
      if (_disposed || !mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (_disposed || !mounted) return;
      if (_isAudioError(e) && _withAudio) {
        // Không có quyền micro: vẫn cho quay video không tiếng.
        _withAudio = false;
        showMessage(context, _describe(e));
        await _createController();
        return;
      }
      setState(() => _error = _describe(e));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_starting) return;
    if (state == AppLifecycleState.inactive) {
      // App sắp xuống nền: dừng quay (lưu clip), huỷ đếm ngược, nhả camera
      // để ứng dụng khác dùng được.
      _shooting = false;
      _stopCountdown();
      if (_countdown > 0) setState(() => _countdown = 0);
      final c = _controller;
      if (c == null) return;
      if (_recording) {
        _stopRecording().whenComplete(_releaseCamera);
      } else {
        _releaseCamera();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null && _cameras.isNotEmpty && _error == null) {
        _restartCamera();
      }
    }
  }

  void _releaseCamera() {
    final c = _controller;
    _controller = null;
    if (mounted) setState(() {});
    _cameraLock = _cameraLock.then((_) => c?.dispose());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _recordTimer?.cancel();
    _stopCountdown();
    _shutterFlash.dispose();
    final c = _controller;
    _controller = null;
    _cameraLock.then((_) => c?.dispose());
    super.dispose();
  }

  // --------------------------------------------------------------- Điều khiển
  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _recording || _shooting) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _restartCamera();
  }

  Future<void> _setVideoMode(bool video) async {
    if (_recording || _shooting || _videoMode == video) return;
    setState(() => _videoMode = video);
    // enableAudio chỉ đặt được khi tạo controller → khởi tạo lại.
    await _restartCamera();
  }

  Future<void> _toggleAudio() async {
    if (_recording) return;
    setState(() => _withAudio = !_withAudio);
    await _restartCamera();
  }

  Future<void> _cycleFlash() async {
    final c = _controller;
    if (c == null || !_flashSupported) {
      showMessage(context, 'Camera này không có đèn flash');
      return;
    }
    const order = [
      FlashMode.off,
      FlashMode.auto,
      FlashMode.always,
      FlashMode.torch,
    ];
    final next = order[(order.indexOf(_flash) + 1) % order.length];
    try {
      await c.setFlashMode(next);
      if (mounted) setState(() => _flash = next);
    } on CameraException {
      if (mounted) {
        setState(() => _flashSupported = false);
        showMessage(context, 'Camera này không hỗ trợ đèn flash');
      }
    }
  }

  IconData get _flashIcon => switch (_flash) {
    FlashMode.off => Icons.flash_off_rounded,
    FlashMode.auto => Icons.flash_auto_rounded,
    FlashMode.always => Icons.flash_on_rounded,
    FlashMode.torch => Icons.highlight_rounded,
  };

  Future<void> _setZoom(double z) async {
    final c = _controller;
    if (c == null) return;
    final v = z.clamp(_minZoom, _maxZoom).toDouble();
    setState(() => _zoom = v);
    try {
      await c.setZoomLevel(v);
    } on CameraException {
      // Một số camera không hỗ trợ zoom — bỏ qua.
    }
  }

  /// Chạm để lấy nét: đổi toạ độ chạm sang khoảng 0..1 rồi gọi
  /// setFocusPoint / setExposurePoint (nếu camera hỗ trợ).
  Future<void> _focusAt(TapUpDetails d, BoxConstraints box) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final point = Offset(
      (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
      (d.localPosition.dy / box.maxHeight).clamp(0.0, 1.0),
    );
    setState(() => _focusPoint = d.localPosition);
    try {
      if (c.value.focusPointSupported) await c.setFocusPoint(point);
      if (c.value.exposurePointSupported) await c.setExposurePoint(point);
    } on CameraException {
      // không hỗ trợ — chỉ hiện vòng tròn
    }
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _focusPoint = null);
  }

  void _cycleTimer() {
    if (_shooting) return;
    setState(
      () => _timerSeconds = switch (_timerSeconds) {
        0 => 3,
        3 => 10,
        _ => 0,
      },
    );
  }

  // -------------------------------------------------------------- Chụp / quay
  Future<void> _onShutter() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (_videoMode) {
      _recording ? await _stopRecording() : await _startRecording();
      return;
    }
    if (_shooting || c.value.isTakingPicture) return; // chống bấm đúp
    _shooting = true;
    if (_timerSeconds > 0) {
      await _runCountdown();
      if (!mounted || !_shooting) return; // bị huỷ giữa chừng
    }
    await _takePicture();
    _shooting = false;
  }

  /// Đếm ngược bằng Timer.periodic; hoàn thành khi về 0.
  Future<void> _runCountdown() {
    final done = _countdownDone = Completer<void>();
    setState(() => _countdown = _timerSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        if (!done.isCompleted) done.complete();
        return;
      }
      HapticFeedback.selectionClick();
      setState(() => _countdown--);
      if (_countdown <= 0) {
        t.cancel();
        if (!done.isCompleted) done.complete();
      }
    });
    return done.future;
  }

  /// Huỷ đếm ngược: dừng Timer và báo cho _onShutter biết để không chụp.
  void _stopCountdown() {
    _countdownTimer?.cancel();
    final done = _countdownDone;
    if (done != null && !done.isCompleted) done.complete();
  }

  void _cancelCountdown() {
    _stopCountdown();
    setState(() {
      _countdown = 0;
      _shooting = false;
    });
  }

  Future<void> _takePicture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      _shutterFlash.forward(from: 0);
      final file = await c.takePicture();
      if (mounted) setState(() => _captures.insert(0, Capture(file, false)));
    } on CameraException catch (e) {
      if (mounted) showMessage(context, _describe(e));
    }
  }

  Future<void> _startRecording() async {
    final c = _controller;
    if (c == null || c.value.isRecordingVideo) return;
    try {
      await c.startVideoRecording();
      _recordTime = Duration.zero;
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordTime += const Duration(seconds: 1));
      });
      if (mounted) setState(() => _recording = true);
    } on CameraException catch (e) {
      if (mounted) showMessage(context, _describe(e));
    }
  }

  Future<void> _stopRecording() async {
    final c = _controller;
    _recordTimer?.cancel();
    if (c == null || !c.value.isRecordingVideo) {
      if (mounted) setState(() => _recording = false);
      return;
    }
    try {
      final file = await c.stopVideoRecording();
      if (mounted) {
        setState(() {
          _recording = false;
          _captures.insert(0, Capture(file, true));
        });
      }
    } on CameraException catch (e) {
      if (mounted) {
        setState(() => _recording = false);
        showMessage(context, _describe(e));
      }
    }
  }

  void _openGallery() {
    if (_captures.isEmpty) return;
    Navigator.of(context)
        .push(fadeRoute(CaptureGallery(captures: _captures)))
        .then((_) {
          if (mounted) setState(() {}); // ảnh có thể đã bị xoá
        });
  }

  // ------------------------------------------------------------------ Giao diện
  @override
  Widget build(BuildContext context) {
    // Màn hình camera luôn dùng theme Tối.
    return Theme(data: AppTheme.dark(), child: _buildScaffold(_controller));
  }

  Widget _buildScaffold(CameraController? c) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text('Đề tài ${feature.index} · ${feature.title}'),
        actions: [
          if (!_videoMode)
            IconButton(
              tooltip: _timerSeconds == 0
                  ? 'Hẹn giờ: tắt'
                  : 'Hẹn giờ: $_timerSeconds giây',
              onPressed: _cycleTimer,
              icon: Badge(
                isLabelVisible: _timerSeconds > 0,
                label: Text('$_timerSeconds'),
                child: Icon(
                  _timerSeconds == 0
                      ? Icons.timer_off_rounded
                      : Icons.timer_rounded,
                ),
              ),
            ),
          if (_videoMode)
            IconButton(
              tooltip: _withAudio ? 'Ghi âm: bật' : 'Ghi âm: tắt',
              onPressed: _recording ? null : _toggleAudio,
              icon: Icon(
                _withAudio ? Icons.mic_rounded : Icons.mic_off_rounded,
              ),
            ),
          IconButton(
            tooltip: _flashSupported ? 'Đèn flash' : 'Không có đèn flash',
            icon: Icon(
              _flashSupported ? _flashIcon : Icons.flash_off_rounded,
              color: _flashSupported ? null : Colors.white38,
            ),
            onPressed: _cycleFlash,
          ),
          FeatureInfoButton(feature: feature),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_error != null)
            ErrorState(
              message: _error!,
              icon: Icons.no_photography_rounded,
              onRetry: _init,
            )
          else if (c == null || !c.value.isInitialized)
            const LoadingState(message: 'Đang mở camera...')
          else
            Center(
              child: AspectRatio(
                aspectRatio: 1 / c.value.aspectRatio,
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    onScaleStart: (_) => _baseZoom = _zoom,
                    onScaleUpdate: (d) => _setZoom(_baseZoom * d.scale),
                    onTapUp: (d) => _focusAt(d, box),
                    child: Stack(
                      children: [
                        Positioned.fill(child: CameraPreview(c)),
                        if (_focusPoint != null)
                          Positioned(
                            left: _focusPoint!.dx - 32,
                            top: _focusPoint!.dy - 32,
                            child: const _FocusRing(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Hiệu ứng nháy trắng khi chụp
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _shutterFlash,
              builder: (_, _) => ColoredBox(
                color: Colors.white.withValues(
                  alpha: _shutterFlash.isAnimating
                      ? .8 * (1 - _shutterFlash.value)
                      : 0,
                ),
              ),
            ),
          ),
          // Đếm ngược hẹn giờ
          if (_countdown > 0)
            Center(
              child: GestureDetector(
                onTap: _cancelCountdown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_countdown',
                      style: const TextStyle(
                        fontSize: 120,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 16)],
                      ),
                    ),
                    const Text(
                      'Chạm để huỷ',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          // Đồng hồ quay video
          if (_recording)
            Positioned(
              top: topPad + 64,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.circle, size: 10, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        Fmt.clock(_recordTime),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (!_withAudio) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.mic_off_rounded, size: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          // Thanh điều khiển dưới
          Positioned(left: 0, right: 0, bottom: 0, child: _controls()),
        ],
      ),
    );
  }

  Widget _controls() {
    final busy = _recording || _shooting;
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black87],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_maxZoom > _minZoom)
            Row(
              children: [
                const Icon(Icons.zoom_out_rounded, size: 20),
                Expanded(
                  child: Slider(
                    value: _zoom,
                    min: _minZoom,
                    max: _maxZoom,
                    activeColor: feature.colors.first,
                    onChanged: _setZoom,
                  ),
                ),
                Text('${_zoom.toStringAsFixed(1)}x'),
              ],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ModeChip(
                label: 'ẢNH',
                active: !_videoMode,
                color: feature.colors.last,
                onTap: busy ? null : () => _setVideoMode(false),
              ),
              const SizedBox(width: 12),
              _ModeChip(
                label: 'VIDEO',
                active: _videoMode,
                color: feature.colors.last,
                onTap: busy ? null : () => _setVideoMode(true),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Thumbnail(captures: _captures, onTap: _openGallery),
              _ShutterButton(
                videoMode: _videoMode,
                recording: _recording,
                onTap: _onShutter,
              ),
              IconButton.filledTonal(
                tooltip: 'Đổi camera trước/sau',
                iconSize: 28,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white12,
                  fixedSize: const Size(56, 56),
                ),
                onPressed: _cameras.length > 1 && !busy ? _switchCamera : null,
                icon: const Icon(
                  Icons.cameraswitch_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FocusRing extends StatelessWidget {
  const _FocusRing();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.4, end: 1),
      duration: const Duration(milliseconds: 250),
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.amberAccent, width: 2),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.captures, required this.onTap});
  final List<Capture> captures;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = captures.isEmpty ? null : captures.first;
    return Semantics(
      button: true,
      label: 'Ảnh và video đã chụp',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 2),
            color: Colors.white10,
            image: first != null && !first.isVideo
                ? DecorationImage(
                    image: ResizeImage(
                      FileImage(File(first.file.path)),
                      width: 160,
                    ),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: first == null
              ? const Icon(Icons.photo_library_outlined)
              : first.isVideo
              ? const Icon(Icons.videocam_rounded)
              : null,
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? color : Colors.white10,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ShutterButton extends StatefulWidget {
  const _ShutterButton({
    required this.videoMode,
    required this.recording,
    required this.onTap,
  });

  final bool videoMode;
  final bool recording;
  final VoidCallback onTap;

  @override
  State<_ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<_ShutterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final inner = widget.videoMode ? AppColors.danger : Colors.white;
    return Semantics(
      button: true,
      label: widget.videoMode
          ? (widget.recording ? 'Dừng quay' : 'Bắt đầu quay')
          : 'Chụp ảnh',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? .9 : 1,
          duration: const Duration(milliseconds: 100),
          child: Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.recording ? 30 : 64,
                height: widget.recording ? 30 : 64,
                decoration: BoxDecoration(
                  color: inner,
                  borderRadius: BorderRadius.circular(
                    widget.recording ? 8 : 40,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
