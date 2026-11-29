import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme.dart';

/// 液态玻璃组件：参照 LiquidLens（https://github.com/DevBehindYou/LiquidLens）
/// 的「真折射」模型 + liquid_glass_renderer 的 GPU 实现。
///
/// LiquidLens 的核心结论：**模糊不是液态玻璃**。玻璃的定义性特征是边缘折射：
/// 圆角超椭圆轮廓 h(x) = (1-(1-x)^4)^(1/4) → 斜率 → Snell 定律（空气 n=1 → 玻璃 n=1.5）
/// → 沿外法线方向位移 → 边缘放大。liquid_glass_renderer 内部就是同一套 SDF + 折射，
/// 所以这里只负责把「Regular / Clear 两种材质 + 运动高光 + 语义着色」映射成它的参数。
///
/// 使用约束（LiquidLens 的 DO / AVOID）：
/// * blur 保持 ≤ 4，否则折射被糊掉；
/// * 玻璃是浮在内容之上的一层，不要 glass-on-glass；
/// * 背景要有内容，纯灰底看不出折射；
/// * 同一层最多 16 个形状（[LiquidGlass.maxShapesPerLayer]）。
class GlassMaterial {
  GlassMaterial._();

  /// Apple 的两种材质：Regular（自适应、略带乳白）/ Clear（更透，用于亮媒体上）。
  static LiquidGlassSettings regular(BuildContext context, {double strength = 1.0}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LiquidGlassSettings(
      thickness: 16 * strength,
      blur: 2.2,
      glassColor: dark ? const Color(0x14FFFFFF) : const Color(0x1AFFFFFF),
      lightIntensity: 0.95,
      ambientStrength: dark ? 0.3 : 0.55,
      refractiveIndex: 1.5,
      chromaticAberration: 0.006,
      saturation: 1.5,
      lightAngle: 0.55 * math.pi,
      blend: 14,
    );
  }

  static LiquidGlassSettings clear(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LiquidGlassSettings(
      thickness: 22,
      blur: 1.2,
      glassColor: dark ? const Color(0x0DFFFFFF) : const Color(0x12FFFFFF),
      lightIntensity: 1.2,
      ambientStrength: dark ? 0.2 : 0.4,
      refractiveIndex: 1.5,
      chromaticAberration: 0.01,
      saturation: 1.35,
      lightAngle: 0.55 * math.pi,
      blend: 18,
    );
  }

  /// 语义着色（LiquidLens 的 lg-tint-*），强度建议 ≤ 0.15。
  static LiquidGlassSettings tinted(BuildContext context, Color tint, {double opacity = 0.12}) {
    final base = regular(context);
    return LiquidGlassSettings(
      thickness: base.thickness,
      blur: base.blur,
      glassColor: tint.withValues(alpha: opacity),
      lightIntensity: base.lightIntensity,
      ambientStrength: base.ambientStrength,
      refractiveIndex: base.refractiveIndex,
      chromaticAberration: base.chromaticAberration,
      saturation: 1.7,
      lightAngle: base.lightAngle,
      blend: base.blend,
    );
  }
}

/// 折射玻璃形状（单个 LiquidGlass，自己独占一层）。
///
/// ```dart
/// Stack(children: [背景, GlassSurface(child: ..., radius: 22)]);
/// ```
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 22,
    this.oval = false,
    this.width,
    this.height,
    this.widthFactor,
    this.heightFactor,
    this.settings,
    this.variant = GlassVariant.regular,
    this.tint,
    this.glow = true,
    this.blur,
    this.motion = true,
  });

  final Widget child;
  final double radius;
  final bool oval;
  final double? width;
  final double? height;
  final double? widthFactor;
  final double? heightFactor;
  final LiquidGlassSettings? settings;
  final GlassVariant variant;
  final Color? tint;
  final bool glow;

  /// 单独覆盖模糊 sigma（默认按材质）
  final double? blur;

  /// 运动高光（指针/触摸跟随的高光，LiquidLens 的 motion-reactive specular）
  final bool motion;

  @override
  Widget build(BuildContext context) {
    var s = settings ??
        (tint != null
            ? GlassMaterial.tinted(context, tint!)
            : variant == GlassVariant.clear
                ? GlassMaterial.clear(context)
                : GlassMaterial.regular(context));
    if (blur != null) {
      s = LiquidGlassSettings(
        visibility: s.visibility,
        glassColor: s.glassColor,
        thickness: s.thickness,
        blur: blur!,
        chromaticAberration: s.chromaticAberration,
        blend: s.blend,
        lightAngle: s.lightAngle,
        lightIntensity: s.lightIntensity,
        ambientStrength: s.ambientStrength,
        refractiveIndex: s.refractiveIndex,
        saturation: s.saturation,
      );
    }
    final shape = oval
        ? const LiquidOval()
        : LiquidRoundedSuperellipse(borderRadius: Radius.circular(radius));
    final core = LiquidGlass(
      shape: shape,
      settings: s,
      clipBehavior: Clip.antiAlias,
      child: glow
          ? GlassGlow(
              glowColor: Colors.white.withValues(alpha: 0.22),
              glowRadius: 0.9,
              child: child,
            )
          : child,
    );
    return SizedBox(
      width: width,
      height: height,
      child: motion ? GlassMotionHighlight(settings: s, child: core) : core,
    );
  }
}

enum GlassVariant { regular, clear }

/// 运动高光：拖动时轻微加大折射与高光强度（指针跟随的手感），松手回弹。
class GlassMotionHighlight extends StatefulWidget {
  const GlassMotionHighlight({super.key, required this.child, required this.settings});

  final Widget child;
  final LiquidGlassSettings settings;

  @override
  State<GlassMotionHighlight> createState() => _GlassMotionHighlightState();
}

class _GlassMotionHighlightState extends State<GlassMotionHighlight> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: _pressed ? 1 : 0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          final s = widget.settings;
          final adjusted = LiquidGlassSettings(
            visibility: s.visibility,
            glassColor: Color.lerp(s.glassColor, Colors.white.withValues(alpha: 0.22), t * 0.6)!,
            thickness: s.thickness * (1 + 0.18 * t),
            blur: s.blur,
            chromaticAberration: s.chromaticAberration,
            blend: s.blend,
            lightAngle: s.lightAngle,
            lightIntensity: s.lightIntensity * (1 + 0.35 * t),
            ambientStrength: s.ambientStrength,
            refractiveIndex: s.refractiveIndex,
            saturation: s.saturation,
          );
          // 高光用一层廉价的反光叠加实现（不改玻璃参数，避免重建采样层）
          return Stack(
            children: [
              child!,
              if (t > 0.01)
                IgnorePointer(
                  child: Opacity(
                    opacity: t * 0.5,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.white.withValues(alpha: 0.28), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// 多个玻璃形状共享一个 [LiquidGlassLayer]，可互相「融合」（导航栏 + 搜索按钮）。
class GlassLayer extends StatelessWidget {
  const GlassLayer({super.key, required this.child, this.settings, this.fake = false});

  final Widget child;
  final LiquidGlassSettings? settings;
  final bool fake;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassLayer(
      settings: settings ?? GlassMaterial.regular(context),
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
    return SizedBox(
      width: width,
      height: height,
      child: LiquidGlass.inLayer(
        shape: oval ? const LiquidOval() : LiquidRoundedSuperellipse(borderRadius: Radius.circular(radius)),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// 圆形玻璃按钮（返回 / 收藏 / 更多）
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
        child: Center(child: Icon(icon, size: iconSize, color: color ?? AppColors.label(context))),
      ),
    );
  }
}

/// 降级玻璃（只做模糊 + 高光描边）：用于长列表滚动中、低端机、或 glass-on-glass 场景。
/// 视觉上保留 Clear 材质的亮度感，但没有折射 —— 绝不当成「真」液态玻璃。
class LiteGlass extends StatelessWidget {
  const LiteGlass({
    super.key,
    required this.child,
    this.radius = 20,
    this.blur = 24,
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
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: tint ?? (dark ? const Color(0x8F1C1C1E) : const Color(0x99FFFFFF)),
            border: border
                ? Border.all(color: dark ? const Color(0x1FFFFFFF) : const Color(0x40FFFFFF), width: 0.7)
                : null,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: dark ? 0.06 : 0.14),
                Colors.white.withValues(alpha: 0.01),
                Colors.white.withValues(alpha: dark ? 0.04 : 0.08),
              ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 只在支持液态玻璃的平台上启用（Impeller / iOS / Android 都支持；
/// 可在设置里关闭 → 全部退回 [LiteGlass]）。
class GlassQuality {
  GlassQuality._();
  static final ValueNotifier<bool> enabled = ValueNotifier(true);
}
