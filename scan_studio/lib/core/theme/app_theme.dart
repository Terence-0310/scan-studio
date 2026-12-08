import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Màu cố định (không đổi theo theme): thương hiệu + màu riêng từng đề tài.
class AppColors {
  AppColors._();

  // Bảng màu chính (Material Design 3) — thống nhất toàn app.
  static const primary = Color(0xFF2563EB);
  static const primaryDark = Color(0xFF1D4ED8);
  static const secondary = Color(0xFF0D9488);
  static const success = Color(0xFF059669);
  static const warning = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);

  /// Nền splash (theo mẫu afgprogrammer) — luôn tối.
  static const splash = Color(0xFF0F172A);

  // Gradient nhận diện từng đề tài (2 màu: sáng → đậm).
  static const brand = [Color(0xFF3B82F6), Color(0xFF2563EB)];
  static const camera = [Color(0xFFFB7185), Color(0xFFE11D48)];
  static const simple = [Color(0xFF14B8A6), Color(0xFF0D9488)];
  static const mobile = [Color(0xFF60A5FA), Color(0xFF2563EB)];
  static const mlkit = [Color(0xFFA78BFA), Color(0xFF7C3AED)];
  static const document = [Color(0xFFF59E0B), Color(0xFFD97706)];
}

/// Token màu phụ thuộc theme (Sáng/Tối). Dùng: `context.p.surface`.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.textSoft,
    required this.textMuted,
    required this.shadow,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color textSoft;
  final Color textMuted;
  final Color shadow;

  static const light = Palette(
    bg: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    text: Color(0xFF17202D),
    textSoft: Color(0xFF64748B),
    textMuted: Color(0xFF94A3B8),
    shadow: Color(0x140F172A),
  );

  static const dark = Palette(
    bg: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surfaceAlt: Color(0xFF273449),
    border: Color(0xFF334155),
    text: Color(0xFFF1F5F9),
    textSoft: Color(0xFFA8B3C7),
    textMuted: Color(0xFF64748B),
    shadow: Color(0x66000000),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      border: l(border, other.border),
      text: l(text, other.text),
      textSoft: l(textSoft, other.textSoft),
      textMuted: l(textMuted, other.textMuted),
      shadow: l(shadow, other.shadow),
    );
  }
}

extension PaletteX on BuildContext {
  Palette get p => Theme.of(this).extension<Palette>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

/// Bo góc & khoảng cách dùng thống nhất.
class Radii {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 22.0;
  static const xl = 28.0;
}

class AppTheme {
  static const font = 'BeVietnamPro';

  static ThemeData light() => _build(Brightness.light, Palette.light);
  static ThemeData dark() => _build(Brightness.dark, Palette.dark);

  static ThemeData _build(Brightness b, Palette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: b,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      error: AppColors.danger,
      surface: p.surface,
      onSurface: p.text,
      outline: p.border,
      outlineVariant: p.border,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: font,
      scaffoldBackgroundColor: p.bg,
      extensions: [p],
    );
    final text = base.textTheme.apply(
      bodyColor: p.text,
      displayColor: p.text,
      fontFamily: font,
    );
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: font,
          color: p.text,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: p.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: b == Brightness.dark
            ? const Color(0xFF334155)
            : const Color(0xFF17202D),
        contentTextStyle: const TextStyle(
          fontFamily: font,
          color: Colors.white,
          fontSize: 14,
        ),
        actionTextColor: const Color(0xFF93C5FD),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textMuted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary.withValues(alpha: .14),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: font,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? AppColors.primary
                : p.textSoft,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? AppColors.primary
                : p.textSoft,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? AppColors.primary.withValues(
                    alpha: b == Brightness.dark ? .22 : .12,
                  )
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (b == Brightness.dark
                      ? const Color(0xFF93C5FD)
                      : AppColors.primary)
                : p.text,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: p.border)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: font, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceAlt,
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(
          fontFamily: font,
          color: p.text,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSoft,
        titleTextStyle: TextStyle(
          fontFamily: font,
          color: p.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: font,
          color: p.textSoft,
          fontSize: 13,
        ),
      ),
      sliderTheme: const SliderThemeData(
        showValueIndicator: ShowValueIndicator.never,
      ),
    );
  }
}

/// Lưu lựa chọn giao diện Sáng / Tối / Theo hệ thống.
class ThemeController {
  ThemeController._();
  static final instance = ThemeController._();
  static const _key = 'theme_mode';

  final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_key);
    mode.value = ThemeMode.values.firstWhere(
      (e) => e.name == v,
      orElse: () => ThemeMode.light,
    );
  }

  Future<void> set(ThemeMode m) async {
    mode.value = m;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, m.name);
  }
}
