import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/widgets/fade_animation.dart';
import 'package:scan_studio/screens/home/home_shell.dart';
import 'package:scan_studio/screens/intro/onboarding_screen.dart';

/// Màn hình chào — chuyển thể từ afgprogrammer/Flutter-Splash-Screen-Animation.
///
/// Chuỗi animation của nút bấm (giữ nguyên ý tưởng gốc):
///  1. scale 1.0 -> 0.8          (300ms)
///  2. width 80 -> 300           (600ms)
///  3. hình tròn trượt sang phải (1000ms)
///  4. hình tròn phóng to x32 phủ kín màn hình (300ms) -> chuyển trang.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final AnimationController _widthController;
  late final AnimationController _positionController;
  late final AnimationController _scale2Controller;

  late final Animation<double> _scaleAnimation;
  late Animation<double> _positionAnimation;
  late final Animation<double> _scale2Animation;

  bool hideIcon = false;
  double _buttonWidth = 300;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation =
        Tween<double>(begin: 1.0, end: 0.8).animate(_scaleController)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _widthController.forward();
          });

    _widthController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _widthController.addStatusListener((status) {
      if (status == AnimationStatus.completed) _positionController.forward();
    });

    _positionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _positionAnimation = const AlwaysStoppedAnimation(0);
    _positionController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => hideIcon = true);
        _scale2Controller.forward();
      }
    });

    _scale2Controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale2Animation =
        Tween<double>(begin: 1.0, end: 32.0).animate(_scale2Controller)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _goNext();
          });
  }

  Future<void> _goNext() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(OnboardingScreen.seenKey) ?? false;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) =>
            seen ? const HomeShell() : const OnboardingScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _widthController.dispose();
    _positionController.dispose();
    _scale2Controller.dispose();
    super.dispose();
  }

  Widget _wave(double top, double delay, double width) => Positioned(
    top: top,
    left: 0,
    child: FadeAnimation(
      delay,
      Container(
        width: width,
        height: 400,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/wave.png'),
            fit: BoxFit.cover,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    _buttonWidth = (width - 40).clamp(80, 300).toDouble();
    // Vị trí cuối của hình tròn = chiều rộng trong của nút - đường kính
    _positionAnimation = Tween<double>(begin: 0, end: _buttonWidth - 20 - 60)
        .animate(
          CurvedAnimation(parent: _positionController, curve: Curves.easeInOut),
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.splash,
        body: SizedBox(
          width: double.infinity,
          child: Stack(
            children: <Widget>[
              _wave(-50, 1, width),
              _wave(-100, 1.3, width),
              _wave(-150, 1.6, width),
              Positioned(
                top: 110,
                left: 0,
                right: 0,
                child: ZoomIn(
                  delay: const Duration(milliseconds: 900),
                  child: Center(
                    child: Pulse(
                      infinite: true,
                      delay: const Duration(milliseconds: 1800),
                      duration: const Duration(milliseconds: 1800),
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF42A5F5), Color(0xFF1E5EFF)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: .5),
                              blurRadius: 40,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 64,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const FadeAnimation(
                      1,
                      Text(
                        'Scan Studio',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 46,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    FadeAnimation(
                      1.3,
                      Text(
                        'Chụp ảnh, quét QR, mã vạch và\nsố hoá tài liệu chỉ với một chạm.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .7),
                          height: 1.4,
                          fontSize: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeAnimation(
                      1.45,
                      Text(
                        'Chủ đề 10 • Quét mã / Camera',
                        style: TextStyle(
                          color: AppColors.primary.withValues(alpha: .9),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 140),
                    FadeAnimation(
                      1.6,
                      AnimatedBuilder(
                        animation: _scaleController,
                        builder: (context, child) => Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Center(
                            child: AnimatedBuilder(
                              animation: _widthController,
                              builder: (context, child) {
                                // width 80 -> _buttonWidth (bản gốc: 80 -> 300)
                                final t = _widthController.value;
                                final w =
                                    80 +
                                    (_buttonWidth - 80) *
                                        Curves.easeOut.transform(t);
                                return Container(
                                  width: w,
                                  height: 80,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(50),
                                    color: Colors.blue.withValues(alpha: .4),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(50),
                                    onTap: () => _scaleController.forward(),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: <Widget>[
                                        AnimatedBuilder(
                                          animation: _positionController,
                                          builder: (context, child) => Positioned(
                                            left: _positionAnimation.value,
                                            child: AnimatedBuilder(
                                              animation: _scale2Controller,
                                              builder: (context, child) =>
                                                  Transform.scale(
                                                    scale:
                                                        _scale2Animation.value,
                                                    child: Container(
                                                      width: 60,
                                                      height: 60,
                                                      decoration:
                                                          const BoxDecoration(
                                                            shape:
                                                                BoxShape.circle,
                                                            color: Colors.blue,
                                                          ),
                                                      child: hideIcon
                                                          ? null
                                                          : const Icon(
                                                              Icons
                                                                  .arrow_forward,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
