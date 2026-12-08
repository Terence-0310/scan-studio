import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/widgets/common.dart';

/// Một ảnh/video vừa chụp trong phiên camera.
class Capture {
  Capture(this.file, this.isVideo);
  final XFile file;
  final bool isVideo;
}

/// Thư viện ảnh/video vừa chụp: xem, phát video, lưu máy, chia sẻ, xoá.
class CaptureGallery extends StatefulWidget {
  const CaptureGallery({super.key, required this.captures});

  /// Danh sách DÙNG CHUNG với màn hình camera (xoá ở đây thì camera cũng
  /// cập nhật theo).
  final List<Capture> captures;

  @override
  State<CaptureGallery> createState() => _CaptureGalleryState();
}

class _CaptureGalleryState extends State<CaptureGallery> {
  List<Capture> get _items => widget.captures;

  Future<void> _save(Capture c) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        await Gal.requestPermission(toAlbum: true);
      }
      if (c.isVideo) {
        await Gal.putVideo(c.file.path, album: 'Scan Studio');
      } else {
        await Gal.putImage(c.file.path, album: 'Scan Studio');
      }
      if (mounted) showMessage(context, 'Đã lưu vào thư viện máy');
    } on GalException catch (e) {
      if (mounted) showMessage(context, 'Lỗi lưu: ${e.type.message}');
    }
  }

  Future<void> _delete(Capture c) async {
    final ok = await confirmAction(
      context,
      title: c.isVideo ? 'Xoá video này?' : 'Xoá ảnh này?',
      message:
          'File tạm trong ứng dụng sẽ bị xoá. Bản đã lưu vào thư viện '
          'máy (nếu có) không bị ảnh hưởng.',
      confirmLabel: 'Xoá',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok) return;
    try {
      final f = File(c.file.path);
      if (await f.exists()) await f.delete();
    } on FileSystemException {
      if (mounted) showMessage(context, 'Không xoá được file này');
      return;
    }
    if (!mounted) return;
    setState(() => _items.remove(c));
    Navigator.of(context).pop(); // đóng bảng chi tiết
    if (_items.isEmpty) Navigator.of(context).pop();
  }

  void _open(Capture c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .55,
                  ),
                  child: c.isVideo
                      ? _VideoView(path: c.file.path)
                      : Image.file(File(c.file.path)),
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
                      onPressed: () => _save(c),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Chia sẻ',
                      icon: Icons.share_rounded,
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(files: [c.file]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Xoá',
                    onPressed: () => _delete(c),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Đã chụp (${_items.length})')),
      body: _items.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.photo_library_outlined,
                title: 'Chưa có ảnh/video',
                subtitle: 'Ảnh và video bạn chụp sẽ hiện ở đây.',
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: _items.length,
              itemBuilder: (context, i) {
                final c = _items[i];
                return GestureDetector(
                  onTap: () => _open(c),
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
                        : Image.file(
                            File(c.file.path),
                            fit: BoxFit.cover,
                            cacheWidth: 300,
                          ),
                  ),
                );
              },
            ),
    );
  }
}

/// Trình phát video đơn giản (package `video_player`).
/// Controller được tạo trong initState và giải phóng trong dispose.
class _VideoView extends StatefulWidget {
  const _VideoView({required this.path});
  final String path;

  @override
  State<_VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<_VideoView> {
  late final VideoPlayerController _ctrl = VideoPlayerController.file(
    File(widget.path),
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() {});
          _ctrl.play();
        })
        .catchError((Object _) {
          if (mounted) setState(() => _error = 'Không phát được video này');
        });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return SizedBox(height: 200, child: ErrorState(message: _error!));
    }
    if (!_ctrl.value.isInitialized) {
      return const SizedBox(height: 200, child: LoadingState());
    }
    return AspectRatio(
      aspectRatio: _ctrl.value.aspectRatio,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          VideoPlayer(_ctrl),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _ctrl,
            builder: (context, v, _) => Center(
              child: IconButton.filled(
                iconSize: 36,
                onPressed: () => v.isPlaying ? _ctrl.pause() : _ctrl.play(),
                icon: Icon(
                  v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
            ),
          ),
          VideoProgressIndicator(_ctrl, allowScrubbing: true),
        ],
      ),
    );
  }
}
