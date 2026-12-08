import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/screens/home/home_shell.dart';

/// Màn hình giới thiệu — chuyển thể từ afgprogrammer/Flutter-App-Intro-With-Indicator.
/// Giữ nguyên: PageView + FadeInUp (animate_do) + indicator co giãn (AnimatedContainer),
/// bố cục đảo ngược ảnh/chữ ở trang giữa. Thay ảnh minh hoạ bằng hình vẽ
/// động phù hợp chủ đề quét mã.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  /// Khoá SharedPreferences: đã xem giới thiệu chưa (chỉ hiện lần đầu).
  static const seenKey = 'seen_onboarding';

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _IntroPage {
  const _IntroPage(this.icon, this.title, this.content, this.colors);
  final IconData icon;
  final String title;
  final String content;
  final List<Color> colors;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController(initialPage: 0);
  int currentIndex = 0;

  static const _pages = [
    _IntroPage(
      Icons.qr_code_scanner_rounded,
      'Quét QR & Barcode',
      'Nhận diện tức thì QR, EAN-13, Code 128, PDF417... bằng camera hoặc ảnh có sẵn.',
      AppColors.mobile,
    ),
    _IntroPage(
      Icons.auto_awesome_rounded,
      'Sức mạnh ML Kit',
      'Google ML Kit xử lý ngay trên thiết bị: nhanh, chính xác và không cần Internet.',
      AppColors.mlkit,
    ),
    _IntroPage(
      Icons.document_scanner_rounded,
      'Số hoá tài liệu',
      'Chụp tài liệu, tự cắt viền, lọc màu và xuất PDF chỉ trong vài giây.',
      AppColors.document,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.seenKey, true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const HomeShell(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = currentIndex == _pages.length - 1;
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8),
            child: TextButton(
              onPressed: _finish,
              child: Text(
                'Bỏ qua',
                style: TextStyle(
                  color: p.textSoft,
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          PageView(
            onPageChanged: (int page) => setState(() => currentIndex = page),
            controller: _pageController,
            children: <Widget>[
              for (var i = 0; i < _pages.length; i++)
                makePage(page: _pages[i], reverse: i == 1),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 40, left: 30, right: 30),
            child: Row(
              children: [
                Row(children: _buildIndicator()),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: isLast ? 150 : 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _pages[currentIndex].colors,
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        if (isLast) {
                          _finish();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                      child: Center(
                        child: isLast
                            ? const Text(
                                'Bắt đầu',
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              )
                            : const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _illustration(_IntroPage page) {
    return SizedBox(
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // vòng sóng lan toả
          for (var i = 0; i < 3; i++)
            Pulse(
              infinite: true,
              delay: Duration(milliseconds: 300 * i),
              duration: const Duration(milliseconds: 2200),
              child: Container(
                width: 250 - i * 50.0,
                height: 250 - i * 50.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: page.colors.first.withValues(alpha: .07 + i * .05),
                ),
              ),
            ),
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              gradient: LinearGradient(
                colors: page.colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: page.colors.last.withValues(alpha: .4),
                  blurRadius: 36,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Icon(page.icon, size: 64, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget makePage({required _IntroPage page, bool reverse = false}) {
    return Container(
      padding: const EdgeInsets.only(left: 40, right: 40, bottom: 80),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (!reverse) ...[
            FadeInUp(child: _illustration(page)),
            const SizedBox(height: 30),
          ],
          FadeInUp(
            duration: const Duration(milliseconds: 900),
            child: Text(
              page.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.p.text,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 20),
          FadeInUp(
            duration: const Duration(milliseconds: 1200),
            child: Text(
              page.content,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.p.textSoft,
                fontSize: 17,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (reverse) ...[
            const SizedBox(height: 30),
            FadeInUp(
              duration: const Duration(milliseconds: 1400),
              child: _illustration(page),
            ),
          ],
        ],
      ),
    );
  }

  Widget _indicator(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 6,
      width: isActive ? 30 : 6,
      margin: const EdgeInsets.only(right: 5),
      decoration: BoxDecoration(
        color: isActive
            ? _pages[currentIndex].colors.first
            : context.p.textMuted.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }

  List<Widget> _buildIndicator() => [
    for (int i = 0; i < _pages.length; i++) _indicator(currentIndex == i),
  ];
}
