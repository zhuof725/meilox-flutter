import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../icons.dart';

/// 页面顶部右侧的「药丸」控件：迷你音乐按钮 + 头像（首页/媒体库右上角）。
class TopPillButton extends StatelessWidget {
  const TopPillButton({
    super.key,
    this.onTap,
    this.showMenu = false,
    this.onMenuTap,
    this.avatarUrl = '',
  });

  final VoidCallback? onTap;
  final bool showMenu;
  final VoidCallback? onMenuTap;
  final String avatarUrl;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1C1C1E).withValues(alpha: 0.86) : Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: dark ? const Color(0x1FFFFFFF) : const Color(0x14000000), width: 0.6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Icon(Sf.list, size: 19, color: AppColors.label(context)),
                      const SizedBox(width: 3),
                      Icon(Sf.music, size: 17, color: AppColors.label(context)),
                    ],
                  ),
                ),
              ),
              if (showMenu) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onMenuTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Sf.line3, size: 20, color: AppColors.label(context)),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onTap,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.defaultAccent,
                    image: avatarUrl.isEmpty ? null : DecorationImage(image: NetworkImage(avatarUrl), fit: BoxFit.cover),
                  ),
                  child: avatarUrl.isEmpty
                      ? const Icon(Icons.person, size: 18, color: Colors.white)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 大标题（首页 / 媒体库 / 发现 顶部 34pt 粗体）
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: AppType.largeTitle.copyWith(color: AppColors.label(context))),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// 分区标题：22pt 粗体 + 可点箭头
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onTap, this.chevron = false, this.trailing});

  final String title;
  final VoidCallback? onTap;
  final bool chevron;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
        child: Row(
          children: [
            Text(title, style: AppType.section.copyWith(color: AppColors.label(context))),
            if (chevron) ...[
              const SizedBox(width: 4),
              Icon(Sf.chevronRight, size: 22, color: AppColors.label(context)),
            ],
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

/// 方形封面（带圆角 / 占位）
class Cover extends StatelessWidget {
  const Cover(this.url, {super.key, this.size, this.radius = 8, this.width, this.height, this.borderRadius});

  final String url;
  final double? size;
  final double radius;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final w = width ?? size;
    final h = height ?? size;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
        borderRadius: borderRadius ?? BorderRadius.circular(radius),
        image: url.isEmpty
            ? null
            : DecorationImage(image: NetworkImage(url), fit: BoxFit.cover, onError: (_, __) {}),
      ),
      child: url.isEmpty
          ? Center(child: Icon(Sf.music, color: dark ? Colors.white24 : Colors.black26, size: (w ?? 40) * 0.4))
          : null,
    );
  }
}

/// 圆形头像
class Avatar extends StatelessWidget {
  const Avatar(this.url, {super.key, this.size = 40});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.defaultAccent,
        image: url.isEmpty ? null : DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
      ),
    );
  }
}

/// 胶囊分段控件（媒体库：歌曲 歌单 专辑 下载 云盘 历史）
class CapsuleSegmented extends StatefulWidget {
  const CapsuleSegmented({super.key, required this.items, required this.index, required this.onChanged});

  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<CapsuleSegmented> createState() => _CapsuleSegmentedState();
}

class _CapsuleSegmentedState extends State<CapsuleSegmented> {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFEDEDF0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: List.generate(widget.items.length, (i) {
          final selected = i == widget.index;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? (dark ? const Color(0xFF3A3A3C) : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: selected
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 1))]
                      : null,
                ),
                child: Text(
                  widget.items[i],
                  style: AppType.subhead.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppColors.label(context) : AppColors.secondaryLabel(context),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
