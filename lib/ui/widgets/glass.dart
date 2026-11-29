import 'dart:math' as math;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme.dart';

/// 液态玻璃封装（liquid_glass_renderer）。
///
/// iOS 27 的玻璃是「超椭圆 + 高光描边 + 轻微折射」。这里提供两层 API：
/// * [GlassSurface] —— 单个玻璃形状（导航胶囊、迷你播放器、悬浮按钮）。
/// * [GlassLayer] / [GlassInLayer] —— 多个形状在同一层里互相融合（tab 栏 + 搜索按钮）。
class GlassSettings {
  GlassSettings._();

  static LiquidGlassSettings light({double thickness = 14, double blur = 0.0}) => LiquidGlassSettings(
        thickness: thickness,
        blur: blur,
        glassColor: const Color(0x18FFFFFF),
        lightIntensity: 0.55,
        ambientStrength: 0.35,
        refractiveIndex: 1.45,
        chromaticAberration: 0.004,
        saturation: 1.15,
        lightAngle: 0.6 * math.pi,
        blend: 22,
      );

  static LiquidGlassSettings dark({double thickness = 14, double blur = 0.0}) => LiquidGlassSettings(
        thickness: thickness,
        blur: blur,
        glassColor: const Color(0x14FFFFFF),
        lightIntensity: 0.45,
        ambientStrength: 0.22,
        refractiveIndex: 1.45,
        chromaticAberration: 0.004,
        saturation: 1.1,
        lightAngle: 0.6 * math.pi,
        blend: 22,
      );

  static LiquidGlassSettings of(BuildContext context, {double thickness = 14, double blur = 0}) =>
      Theme.of(context).brightness == Brightness.dark
          ? dark(thickness: thickness, blur: blur)
          : light(thickness: thickness, blur: blur);
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 22,
    this.thickness = 14,
    this.blur = 0,
    this.oval = false,
    this.width,
    this.height,
    this.settings,
    this.fake = false,
  });

  final Widget child;
  final double radius;
  final double thickness;
  final double blur;
  final bool oval;
  final double? width;
  final double? height;
  final LiquidGlassSettings? settings;
  final bool fake;

  @override
  Widget build(BuildContext context) {
    final shape = oval ? const LiquidOval() : LiquidRoundedSuperellipse(borderRadius: Radius.circular(radius));
    return SizedBox(
      width: width,
      height: height,
      child: LiquidGlass(
        shape: shape,
        fake: fake,
        settings: settings ?? GlassSettings.of(context, thickness: thickness, blur: blur),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// 圆形玻璃按钮（返回、i、星标、工具栏图标）
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    this.size = 44,
    this.onTap,
    this.iconSize = 20,
    this.color,
  });

  final IconData icon;
  final double size;
  final VoidCallback? onTap;
  final double iconSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: GlassSurface(
        oval: true,
        width: size,
        height: size,
        thickness: 12,
        child: Center(
          child: Icon(icon, size: iconSize, color: color ?? AppColors.label(context)),
        ),
      ),
    );
  }
}

class GlassLayer extends StatelessWidget {
  const GlassLayer({super.key, required this.child, this.settings, this.fake = false});

  final Widget child;
  final LiquidGlassSettings? settings;
  final bool fake;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassLayer(
      settings: settings ?? GlassSettings.of(context),
      fake: fake,
      child: child,
    );
  }
}

class GlassInLayer extends StatelessWidget {
  const GlassInLayer({
    super.key,
    required this.child,
    this.radius = 22,
    this.oval = false,
    this.width,
    this.height,
  });

  final Widget child;
  final double radius;
  final bool oval;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final shape = oval ? const LiquidOval() : LiquidRoundedSuperellipse(borderRadius: Radius.circular(radius));
    return SizedBox(
      width: width,
      height: height,
      child: LiquidGlass.inLayer(
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// 极简版玻璃（低端机降级 / 列表里的小控件），用 BackdropFilter，几乎不耗 GPU。
class LiteGlass extends StatelessWidget {
  const LiteGlass({
    super.key,
    required this.child,
    this.radius = 20,
    this.blur = 20,
    this.tint,
    this.width,
    this.height,
    this.oval = false,
    this.border = true,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color? tint;
  final double? width;
  final double? height;
  final bool oval;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = oval ? const CircleBorder() : RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius));
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: tint ?? (dark ? const Color(0x991C1C1E) : const Color(0xB3FFFFFF)),
            border: border
                ? Border.all(
                    color: dark ? const Color(0x1FFFFFFF) : const Color(0x33FFFFFF),
                    width: 0.6,
                  )
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
