import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// 播放器背景：封面放大 + 模糊 + 压暗（原项目 AmbientBackground / FluidBackground）。
class CoverBlurBackground extends StatelessWidget {
  const CoverBlurBackground({super.key, required this.url, this.darken = 0.3, this.blur = 70});

  final String url;
  final double darken;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF1C1C1E)),
        if (url.isNotEmpty)
          Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            loadingBuilder: (c, child, p) => p == null ? child : const SizedBox.shrink(),
          ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(color: Colors.black.withValues(alpha: darken)),
        ),
        // 顶部更深 + 底部更深，保证文字可读
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.08),
                Colors.black.withValues(alpha: 0.02),
                Colors.black.withValues(alpha: 0.28),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 详情页（歌单/专辑/歌手）背景：封面柔和铺底 + 与主题色融合
class DetailBackdrop extends StatelessWidget {
  const DetailBackdrop({super.key, required this.url, this.accent});

  final String url;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = accent ?? const Color(0xFF5A4A4A);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: dark ? Colors.black : Colors.white),
        Positioned(
          top: -140,
          left: -80,
          right: -80,
          height: 520,
          child: ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: url.isEmpty
                  ? Container(color: tint)
                  : Opacity(
                      opacity: dark ? 0.5 : 0.35,
                      child: Image.network(url, fit: BoxFit.cover),
                    ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.35, 0.62],
              colors: [
                (dark ? Colors.black : Colors.white).withValues(alpha: 0.0),
                (dark ? Colors.black : Colors.white).withValues(alpha: dark ? 0.55 : 0.45),
                dark ? Colors.black : Colors.white,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
