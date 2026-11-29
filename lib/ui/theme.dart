import 'dart:ui';

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// MeiloX 主题：Apple Music 风格 + iOS 系统色。
/// 取自原项目 `ui/theme/Theme.kt`。
class AppColors {
  // 浅色
  static const groupedLight = Color(0xFFF2F2F7);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const separatorLight = Color(0xFFE6E6E6);
  static const secondaryLight = Color(0x993C3C43);

  // 深色
  static const groupedDark = Color(0xFF000000);
  static const surfaceDark = Color(0xFF1C1C1E);
  static const surfaceDarkHigh = Color(0xFF2C2C2E);
  static const surfaceDarkHighest = Color(0xFF3A3A3C);
  static const separatorDark = Color(0x2BFFFFFF);
  static const secondaryDark = Color(0xB2EBEBF5);

  static const neteaseRed = Color(0xFFFF383C);
  static const defaultAccent = Color(0xFFEFB8C8);
  static const accentRed = Color(0xFFFF453A);

  static Color grouped(BuildContext c) => isDark(c) ? groupedDark : groupedLight;
  static Color surface(BuildContext c) => isDark(c) ? surfaceDark : surfaceLight;
  static Color secondaryLabel(BuildContext c) => isDark(c) ? secondaryDark : secondaryLight;
  static Color separator(BuildContext c) => isDark(c) ? separatorDark : separatorLight;
  static Color label(BuildContext c) => isDark(c) ? Colors.white : Colors.black;

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
}

/// 强调色（会跟着当前歌曲封面变化，原项目的「歌曲动态主题色」）。
class Accent {
  Accent._();
  static final ValueNotifier<Color> color = ValueNotifier(AppColors.accentRed);
  static void update(Color c) => color.value = c;

  /// 从封面主色取出一个适合做强调色的版本。
  static Color fromPalette(List<Color> palette, bool dark) {
    if (palette.isEmpty) return AppColors.accentRed;
    // 选饱和度最高、亮度适中的那个
    Color best = palette.first;
    double bestScore = -1;
    for (final c in palette) {
      final hsv = HSVColor.fromColor(c);
      final score = hsv.saturation * (1 - (hsv.value - 0.6).abs());
      if (score > bestScore) {
        bestScore = score;
        best = c;
      }
    }
    final hsv = HSVColor.fromColor(best);
    final fixed = hsv.withSaturation(hsv.saturation.clamp(0.45, 0.9)).withValue(dark ? hsv.value.clamp(0.6, 0.9) : hsv.value.clamp(0.55, 0.85));
    return fixed.toColor();
  }
}

/// 字体（SF Pro 风格：iOS 用系统字体，Android 上退回到 Roboto/系统无衬线）。
class AppType {
  static TextStyle largeTitle = const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 0.37, height: 1.2);
  static TextStyle title1 = const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: 0.36);
  static TextStyle title2 = const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 0.35);
  static TextStyle title3 = const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.38);
  static TextStyle headline = const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.41);
  static TextStyle body = const TextStyle(fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: -0.41);
  static TextStyle callout = const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: -0.32);
  static TextStyle subhead = const TextStyle(fontSize: 15, fontWeight: FontWeight.w400, letterSpacing: -0.24);
  static TextStyle footnote = const TextStyle(fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: -0.08);
  static TextStyle caption = const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0);
  static TextStyle caption2 = const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 0.07);

  /// 页面大标题下的小标题 / 分区标题（首页「推荐歌单」「根据你喜爱的歌曲推荐」）
  static TextStyle section = const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 0.35);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: AppColors.accentRed,
    onPrimary: Colors.white,
    secondary: AppColors.accentRed,
    onSecondary: Colors.white,
    error: const Color(0xFFFF4245),
    onError: Colors.white,
    surface: dark ? AppColors.groupedDark : AppColors.groupedLight,
    onSurface: dark ? Colors.white : Colors.black,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.groupedDark : AppColors.groupedLight,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    fontFamily: null,
    textTheme: TextTheme(
      bodyLarge: AppType.body,
      bodyMedium: AppType.subhead,
      bodySmall: AppType.footnote,
      titleLarge: AppType.title2,
      titleMedium: AppType.headline,
      labelLarge: AppType.callout,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

/// 页面下边距：给悬浮 tab 栏 + 迷你播放器留位置
const kBottomBarHeight = 58.0;
const kMiniPlayerHeight = 44.0;

/// 数字格式化：8765 万 / 1.2 亿
String formatCount(num n) {
  if (n >= 100000000) return '${(n / 100000000).toStringAsFixed(1)}亿';
  if (n >= 10000) {
    final v = n / 10000;
    return '${v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}万';
  }
  return '$n';
}

String formatDuration(int ms) {
  final d = Duration(milliseconds: ms);
  final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (d.inHours > 0) return '${d.inHours}:$m:$s';
  return '$m:$s';
}

/// 早上好 / 下午好 / 晚上好（原项目 DateUtils.getGreeting）
String greeting() {
  final h = DateTime.now().hour;
  if (h < 6) return '夜深了';
  if (h < 12) return '早上好';
  if (h < 18) return '下午好';
  return '晚上好';
}
