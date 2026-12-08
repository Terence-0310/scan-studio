import 'dart:io';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/widgets/common.dart';

/// Kết quả của màn hình cắt: ảnh trang đã xử lý + bộ lọc đã chọn.
class CropResult {
  const CropResult(this.path, this.filter);
  final String path;
  final DocFilter filter;
}

/// Trình quét tài liệu tích hợp (không cần Google Play Services):
/// Bước 1 — kéo 4 góc (đã tự dò viền giấy).
/// Bước 2 — nắn phối cảnh + chọn bộ lọc -> trả về [CropResult].
class DocCropScreen extends StatefulWidget {
  const DocCropScreen({
    super.key,
    required this.imagePath,
    required this.colors,
  });

  final String imagePath;
  final List<Color> colors;

  @override
  State<DocCropScreen> createState() => _DocCropScreenState();
}

class _DocCropScreenState extends State<DocCropScreen> {
  PreparedImage? _prepared;
  List<Offset> _corners = [];
  int? _dragging;

  bool _busy = true;
  String? _error;
  int _step = 0; // 0: chỉnh góc, 1: bộ lọc
  DocFilter _filter = DocFilter.enhance;
  final Map<DocFilter, Uint8List> _results = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await DocProcessing.prepare(widget.imagePath);
      if (!mounted) return;
      setState(() {
        _prepared = p;
        _corners = List.of(p.corners);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không đọc được ảnh này. Hãy chọn ảnh JPG/PNG khác.';
      });
    }
  }

  /// Chạy một tác vụ xử lý ảnh với vòng xoay chờ; lỗi thì báo cho người
  /// dùng và luôn tắt vòng xoay (không bao giờ treo màn hình).
  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (_) {
      if (mounted) showMessage(context, 'Xử lý ảnh thất bại, hãy thử lại');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rotate() async {
    final p = _prepared;
    if (p == null || _busy) return;
    await _run(() async {
      final rotated = await DocProcessing.rotatePrepared(p);
      if (!mounted) return;
      _prepared = rotated;
      _corners = List.of(rotated.corners);
    });
  }

  Future<void> _toFilters() async {
    _results.clear();
    await _run(() async {
      await _render(_filter);
      _step = 1;
    });
  }

  Future<void> _render(DocFilter f) async {
    if (_results.containsKey(f)) return;
    _results[f] = await DocProcessing.warp(_prepared!.bytes, _corners, f);
  }

  Future<void> _selectFilter(DocFilter f) async {
    if (_busy) return;
    setState(() => _filter = f);
    if (!_results.containsKey(f)) await _run(() => _render(f));
  }

  /// Ghi ảnh trang vào thư mục TẠM. Khi người dùng bấm "Lưu tài liệu",
  /// DocumentRepository mới chép sang bộ nhớ lâu dài.
  Future<void> _save() async {
    final bytes = _results[_filter];
    if (bytes == null) return;
    await _run(() async {
      final dir = await getTemporaryDirectory();
      final f = File(
        '${dir.path}/page_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await f.writeAsBytes(bytes);
      if (mounted) Navigator.of(context).pop(CropResult(f.path, _filter));
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      // Trình chỉnh ảnh luôn dùng theme Tối để ảnh nổi bật.
      child: Theme(
        data: AppTheme.dark(),
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_step == 0 ? 'Căn chỉnh 4 góc' : 'Chọn bộ lọc'),
                Text(
                  'Bước ${_step + 1}/2',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Palette.dark.textSoft,
                  ),
                ),
              ],
            ),
            actions: [
              if (_step == 0)
                IconButton(
                  tooltip: 'Xoay 90°',
                  onPressed: _busy ? null : _rotate,
                  icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
                ),
              if (_step == 0)
                IconButton(
                  tooltip: 'Đặt lại',
                  onPressed: _busy || _prepared == null
                      ? null
                      : () => setState(
                          () => _corners = List.of(_prepared!.corners),
                        ),
                  icon: const Icon(Icons.auto_fix_high_rounded),
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: _step == 0 ? _buildCropper() : _buildPreview(),
                      ),
                    ),
                    if (_busy)
                      const Positioned.fill(
                        child: ColoredBox(
                          color: Colors.black38,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _buildBottom(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCropper() {
    if (_error != null) {
      return ErrorState(key: const ValueKey('err'), message: _error!);
    }
    final p = _prepared;
    if (p == null) return const SizedBox.shrink();
    return LayoutBuilder(
      key: const ValueKey('crop'),
      builder: (context, box) {
        // Vùng ảnh thực sự hiển thị (BoxFit.contain)
        const pad = 24.0;
        final avail = Size(box.maxWidth - pad * 2, box.maxHeight - pad * 2);
        final scale = (avail.width / p.width) < (avail.height / p.height)
            ? avail.width / p.width
            : avail.height / p.height;
        final dw = p.width * scale, dh = p.height * scale;
        final rect = Rect.fromLTWH(
          (box.maxWidth - dw) / 2,
          (box.maxHeight - dh) / 2,
          dw,
          dh,
        );
        Offset toScreen(Offset n) => Offset(
          rect.left + n.dx * rect.width,
          rect.top + n.dy * rect.height,
        );
        Offset toNorm(Offset s) => Offset(
          ((s.dx - rect.left) / rect.width).clamp(0.0, 1.0),
          ((s.dy - rect.top) / rect.height).clamp(0.0, 1.0),
        );

        return GestureDetector(
          onPanStart: (d) {
            var best = -1;
            var bestDist = 60.0;
            for (var i = 0; i < 4; i++) {
              final dist = (toScreen(_corners[i]) - d.localPosition).distance;
              if (dist < bestDist) {
                bestDist = dist;
                best = i;
              }
            }
            if (best >= 0) {
              HapticFeedback.selectionClick();
              setState(() => _dragging = best);
            }
          },
          onPanUpdate: (d) {
            final i = _dragging;
            if (i == null) return;
            setState(() => _corners[i] = toNorm(d.localPosition));
          },
          onPanEnd: (_) => setState(() => _dragging = null),
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: rect,
                child: Image.memory(
                  p.bytes,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _QuadPainter(
                    points: _corners.map(toScreen).toList(),
                    color: widget.colors.first,
                    dragging: _dragging,
                  ),
                ),
              ),
              // Kính lúp khi kéo góc
              if (_dragging != null)
                Positioned(
                  left: toScreen(_corners[_dragging!]).dx < box.maxWidth / 2
                      ? box.maxWidth - 130
                      : 20,
                  top: 20,
                  child: ClipOval(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: widget.colors.first,
                          width: 3,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: OverflowBox(
                        maxWidth: double.infinity,
                        maxHeight: double.infinity,
                        child: Transform.translate(
                          offset: Offset(
                            (0.5 - _corners[_dragging!].dx) * dw * 2.5,
                            (0.5 - _corners[_dragging!].dy) * dh * 2.5,
                          ),
                          child: SizedBox(
                            width: dw * 2.5,
                            height: dh * 2.5,
                            child: Image.memory(
                              p.bytes,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreview() {
    final bytes = _results[_filter];
    return Padding(
      key: const ValueKey('preview'),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: bytes == null
            ? const SizedBox.shrink()
            : ZoomIn(
                duration: const Duration(milliseconds: 400),
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: widget.colors.first.withValues(alpha: .35),
                        blurRadius: 30,
                      ),
                    ],
                  ),
                  child: Image.memory(bytes, gaplessPlayback: true),
                ),
              ),
      ),
    );
  }

  Widget _buildBottom() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.paddingOf(context).bottom + 18,
      ),
      decoration: BoxDecoration(
        color: Palette.dark.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.xl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_step == 1) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final f in DocFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.label),
                        selected: _filter == f,
                        showCheckmark: false,
                        selectedColor: widget.colors.last,
                        labelStyle: TextStyle(
                          fontFamily: AppTheme.font,
                          fontWeight: FontWeight.w600,
                          color: _filter == f
                              ? Colors.white
                              : Palette.dark.text,
                        ),
                        onSelected: _busy ? null : (_) => _selectFilter(f),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.touch_app_rounded,
                    size: 18,
                    color: Palette.dark.textSoft,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Kéo các chấm tròn tới 4 góc tờ giấy',
                    style: TextStyle(color: Palette.dark.textSoft),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              if (_step == 1) ...[
                Expanded(
                  child: SecondaryButton(
                    label: 'Quay lại',
                    icon: Icons.crop_rounded,
                    onPressed: () => setState(() => _step = 0),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: _step == 0 ? 'Cắt & nắn thẳng' : 'Lưu trang',
                  icon: _step == 0
                      ? Icons.crop_free_rounded
                      : Icons.check_rounded,
                  colors: widget.colors,
                  onPressed: _busy || _prepared == null
                      ? null
                      : (_step == 0 ? _toFilters : _save),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter({required this.points, required this.color, this.dragging});

  final List<Offset> points;
  final Color color;
  final int? dragging;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon(points, true);
    final dim = Path()
      ..addRect(Offset.zero & size)
      ..addPath(path, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: .5));
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: .12));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (var i = 0; i < points.length; i++) {
      final r = dragging == i ? 18.0 : 13.0;
      canvas.drawCircle(
        points[i],
        r + 4,
        Paint()..color = color.withValues(alpha: .35),
      );
      canvas.drawCircle(points[i], r, Paint()..color = Colors.white);
      canvas.drawCircle(points[i], r - 5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) =>
      old.points != points || old.dragging != dragging;
}
