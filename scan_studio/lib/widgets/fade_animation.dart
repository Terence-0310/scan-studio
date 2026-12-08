import 'package:flutter/material.dart';

/// Port sang Flutter 3 (null-safety) của widget `FadeAnimation`
/// trong repo afgprogrammer/Flutter-Splash-Screen-Animation.
///
/// Bản gốc dùng `simple_animations` 1.x (MultiTrackTween/ControlledAnimation)
/// nay đã bị gỡ khỏi package, nên được viết lại bằng AnimationController:
/// - opacity: 0 -> 1
/// - translateY: [offsetY] -> 0 (curve easeOut)
/// - [delay] tính theo đơn vị 500ms giống bản gốc.
class FadeAnimation extends StatefulWidget {
  const FadeAnimation(
    this.delay,
    this.child, {
    super.key,
    this.offsetY = -130,
    this.duration = const Duration(milliseconds: 500),
  });

  final double delay;
  final Widget child;
  final double offsetY;
  final Duration duration;

  @override
  State<FadeAnimation> createState() => _FadeAnimationState();
}

class _FadeAnimationState extends State<FadeAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0,
    end: 1,
  ).animate(_controller);
  late final Animation<double> _translateY = Tween<double>(
    begin: widget.offsetY,
    end: 0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: (500 * widget.delay).round()), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: Offset(0, _translateY.value),
          child: child,
        ),
      ),
    );
  }
}
