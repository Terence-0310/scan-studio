import 'package:flutter/material.dart';

/// Lớp phủ khung quét: làm tối xung quanh, 4 góc bo, tia laser chạy lên xuống.
class ScanFrameOverlay extends StatefulWidget {
  const ScanFrameOverlay({
    super.key,
    required this.scanRect,
    this.color = const Color(0xFF2196F3),
    this.success = false,
  });

  final Rect scanRect;
  final Color color;

  /// Khi true, khung chuyển màu xanh lá (đã quét được).
  final bool success;

  @override
  State<ScanFrameOverlay> createState() => _ScanFrameOverlayState();
}

class _ScanFrameOverlayState extends State<ScanFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _FramePainter(
            rect: widget.scanRect,
            progress: Curves.easeInOut.transform(_controller.value),
            color: widget.success ? const Color(0xFF00E676) : widget.color,
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({
    required this.rect,
    required this.progress,
    required this.color,
  });

  final Rect rect;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));

    // Nền tối có lỗ ở giữa
    final bg = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(bg, Paint()..color = Colors.black.withValues(alpha: .55));

    // 4 góc
    const len = 34.0;
    const r = 24.0;
    final corner = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final l = rect.left, t = rect.top, ri = rect.right, b = rect.bottom;
    final path = Path()
      // trên trái
      ..moveTo(l, t + len)
      ..lineTo(l, t + r)
      ..arcToPoint(Offset(l + r, t), radius: const Radius.circular(r))
      ..lineTo(l + len, t)
      // trên phải
      ..moveTo(ri - len, t)
      ..lineTo(ri - r, t)
      ..arcToPoint(Offset(ri, t + r), radius: const Radius.circular(r))
      ..lineTo(ri, t + len)
      // dưới phải
      ..moveTo(ri, b - len)
      ..lineTo(ri, b - r)
      ..arcToPoint(Offset(ri - r, b), radius: const Radius.circular(r))
      ..lineTo(ri - len, b)
      // dưới trái
      ..moveTo(l + len, b)
      ..lineTo(l + r, b)
      ..arcToPoint(Offset(l, b - r), radius: const Radius.circular(r))
      ..lineTo(l, b - len);
    canvas.drawPath(path, corner);

    // Tia laser + vệt sáng
    final y = rect.top + 14 + (rect.height - 28) * progress;
    final glow = Rect.fromLTRB(rect.left + 14, y - 30, rect.right - 14, y);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0), color.withValues(alpha: .35)],
        ).createShader(glow),
    );
    canvas.drawLine(
      Offset(rect.left + 14, y),
      Offset(rect.right - 14, y),
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3),
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.progress != progress || old.color != color || old.rect != rect;
}
