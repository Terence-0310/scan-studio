import 'dart:async';
import 'dart:io';

import 'package:animate_do/animate_do.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import '../models/feature.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Đề tài 1: Camera (package `camera`).
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _Capture {
  _Capture(this.file, this.isVideo);
  final XFile file;
  final bool isVideo;
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final feature = features[0];

  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _cameraIndex = 0;
  String? _error;

  bool _videoMode = false;
  bool _recording = false;
  Duration _recordTime = Duration.zero;
  Timer? _timer;

  FlashMode _flash = FlashMode.off;
  double _minZoom = 1, _maxZoom = 1, _zoom = 1;
  double _baseZoom = 1;

  final List<_Capture> _captures = [];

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
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'Không tìm thấy camera trên thiết bị');
        return;
      }
      final back = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _cameraIndex = back >= 0 ? back : 0;
      await _startCamera(_cameras[_cameraIndex]);
    } on CameraException catch (e) {
      setState(() => _error = _describe(e));
    }
  }

  String _describe(CameraException e) => switch (e.code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' =>
      'Ứng dụng chưa được cấp quyền Camera.\nHãy cấp quyền trong Cài đặt.',
    'AudioAccessDenied' ||
    'AudioAccessDeniedWithoutPrompt' => 'Chưa cấp quyền Micro để quay video.',
    _ => 'Lỗi camera: ${e.description ?? e.code}',
  };

  Future<void> _startCamera(CameraDescription description) async {
    final old = _controller;
    _controller = null;
    if (mounted) setState(() {});
    await old?.dispose();

    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = (await controller.getMaxZoomLevel()).clamp(1, 8).toDouble();
      _zoom = _minZoom;
      try {
        await controller.setFlashMode(_flash);
      } catch (_) {
        _flash = FlashMode.off;
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (mounted) setState(() => _error = _describe(e));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive) {
      if (controller != null && controller.value.isInitialized) {
        _controller = null;
        controller.dispose();
        if (mounted) setState(() {});
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null && _cameras.isNotEmpty) {
        _startCamera(_cameras[_cameraIndex]);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _shutterFlash.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _recording) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startCamera(_cameras[_cameraIndex]);
  }

  Future<void> _cycleFlash() async {
    final c = _controller;
    if (c == null) return;
    const order = [
      FlashMode.off,
      FlashMode.auto,
      FlashMode.always,
      FlashMode.torch,
    ];
    final next = order[(order.indexOf(_flash) + 1) % order.length];
    try {
      await c.setFlashMode(next);
      setState(() => _flash = next);
    } on CameraException {
      if (mounted) showMessage(context, 'Camera này không hỗ trợ đèn flash');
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
    await c.setZoomLevel(v);
  }

  Future<void> _onShutter() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      if (!_videoMode) {
        if (c.value.isTakingPicture) return;
        _shutterFlash.forward(from: 0);
        final file = await c.takePicture();
        setState(() => _captures.insert(0, _Capture(file, false)));
      } else if (!_recording) {
        await c.startVideoRecording();
        _recordTime = Duration.zero;
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _recordTime += const Duration(seconds: 1));
        });
        setState(() => _recording = true);
      } else {
        _timer?.cancel();
        final file = await c.stopVideoRecording();
        setState(() {
          _recording = false;
          _captures.insert(0, _Capture(file, true));
        });
      }
    } on CameraException catch (e) {
      _timer?.cancel();
      setState(() => _recording = false);
      if (mounted) showMessage(context, _describe(e));
    }
  }

  void _openGallery() {
    if (_captures.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _CaptureGallery(captures: _captures)),
    );
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    // Màn hình camera luôn dùng theme Tối.
    return Theme(data: AppTheme.dark(), child: _buildScaffold(c));
  }

  Widget _buildScaffold(CameraController? c) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text('Đề tài ${feature.index} · ${feature.title}'),
        actions: [
          IconButton(
            tooltip: 'Đèn flash',
            icon: Icon(_flashIcon),
            onPressed: _cycleFlash,
          ),
          FeatureInfoButton(feature: feature),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Preview
          if (_error != null)
            _ErrorView(message: _error!, onRetry: _init)
          else if (c == null || !c.value.isInitialized)
            const Center(child: CircularProgressIndicator())
          else
            GestureDetector(
              onScaleStart: (_) => _baseZoom = _zoom,
              onScaleUpdate: (d) => _setZoom(_baseZoom * d.scale),
              child: Center(
                child: FadeIn(
                  child: AspectRatio(
                    aspectRatio: 1 / c.value.aspectRatio,
                    child: CameraPreview(c),
                  ),
                ),
              ),
            ),
          // Hiệu ứng nháy trắng khi chụp
          IgnorePointer(
            child: FadeTransition(
              opacity: Tween(begin: .8, end: 0.0).animate(_shutterFlash),
              child: AnimatedBuilder(
                animation: _shutterFlash,
                builder: (_, _) => Container(
                  color: _shutterFlash.isAnimating
                      ? Colors.white
                      : Colors.transparent,
                ),
              ),
            ),
          ),
          // Đồng hồ quay
          if (_recording)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 64,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flash(
                        infinite: true,
                        child: const Icon(
                          Icons.circle,
                          size: 10,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _fmt(_recordTime),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          // Thanh điều khiển dưới
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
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
                  // Chế độ Ảnh / Video
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ModeChip(
                        label: 'ẢNH',
                        active: !_videoMode,
                        color: feature.colors.first,
                        onTap: _recording
                            ? null
                            : () => setState(() => _videoMode = false),
                      ),
                      const SizedBox(width: 12),
                      _ModeChip(
                        label: 'VIDEO',
                        active: _videoMode,
                        color: feature.colors.first,
                        onTap: _recording
                            ? null
                            : () => setState(() => _videoMode = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Ảnh vừa chụp
                      GestureDetector(
                        onTap: _openGallery,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, a) =>
                              ScaleTransition(scale: a, child: child),
                          child: Container(
                            key: ValueKey(_captures.length),
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 2),
                              color: Colors.white10,
                              image:
                                  _captures.isNotEmpty &&
                                      !_captures.first.isVideo
                                  ? DecorationImage(
                                      image: FileImage(
                                        File(_captures.first.file.path),
                                      ),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _captures.isEmpty
                                ? const Icon(Icons.photo_library_outlined)
                                : _captures.first.isVideo
                                ? const Icon(Icons.videocam_rounded)
                                : null,
                          ),
                        ),
                      ),
                      // Nút chụp
                      _ShutterButton(
                        videoMode: _videoMode,
                        recording: _recording,
                        onTap: _onShutter,
                      ),
                      // Đổi camera
                      IconButton.filledTonal(
                        iconSize: 28,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white12,
                          fixedSize: const Size(56, 56),
                        ),
                        onPressed: _cameras.length > 1 ? _switchCamera : null,
                        icon: const Icon(
                          Icons.cameraswitch_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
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
        duration: const Duration(milliseconds: 250),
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
    final inner = widget.videoMode ? Colors.redAccent : Colors.white;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? .88 : 1,
        duration: const Duration(milliseconds: 120),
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
              duration: const Duration(milliseconds: 250),
              width: widget.recording ? 30 : 64,
              height: widget.recording ? 30 : 64,
              decoration: BoxDecoration(
                color: inner,
                borderRadius: BorderRadius.circular(widget.recording ? 8 : 40),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_rounded,
              size: 72,
              color: Colors.white54,
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            SecondaryButton(
              label: 'Thử lại',
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Thư viện ảnh/video vừa chụp trong phiên.
class _CaptureGallery extends StatelessWidget {
  const _CaptureGallery({required this.captures});
  final List<_Capture> captures;

  Future<void> _save(BuildContext context, _Capture c) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        await Gal.requestPermission(toAlbum: true);
      }
      if (c.isVideo) {
        await Gal.putVideo(c.file.path, album: 'Scan Studio');
      } else {
        await Gal.putImage(c.file.path, album: 'Scan Studio');
      }
      if (context.mounted) showMessage(context, 'Đã lưu vào thư viện máy');
    } on GalException catch (e) {
      if (context.mounted) showMessage(context, 'Lỗi lưu: ${e.type.message}');
    }
  }

  void _openItem(BuildContext context, _Capture c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: c.isVideo
                  ? Container(
                      height: 220,
                      color: context.p.surfaceAlt,
                      child: const Center(
                        child: Icon(Icons.videocam_rounded, size: 80),
                      ),
                    )
                  : ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .55,
                      ),
                      child: Image.file(File(c.file.path)),
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              c.file.name,
              style: TextStyle(fontSize: 12, color: context.p.textSoft),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Lưu máy',
                    icon: Icons.download_rounded,
                    onPressed: () => _save(context, c),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SecondaryButton(
                    label: 'Chia sẻ',
                    icon: Icons.share_rounded,
                    onPressed: () =>
                        SharePlus.instance.share(ShareParams(files: [c.file])),
                  ),
                ),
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
      appBar: AppBar(title: Text('Đã chụp (${captures.length})')),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: captures.length,
        itemBuilder: (context, i) {
          final c = captures[i];
          return ZoomIn(
            delay: Duration(milliseconds: 40 * i.clamp(0, 12)),
            duration: const Duration(milliseconds: 300),
            child: GestureDetector(
              onTap: () => _openItem(context, c),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: c.isVideo
                    ? Container(
                        color: context.p.surfaceAlt,
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          size: 40,
                          color: AppColors.camera.last,
                        ),
                      )
                    : Image.file(File(c.file.path), fit: BoxFit.cover),
              ),
            ),
          );
        },
      ),
    );
  }
}
