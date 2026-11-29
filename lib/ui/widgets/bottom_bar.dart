import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../data/player.dart';
import '../icons.dart';
import '../player/player_view.dart';
import '../theme.dart';
import 'common.dart';

/// 悬浮胶囊 Tab 栏（原项目 GlasmioNavigationBarWithTrailingItem）
/// 左侧 58dp 高的玻璃胶囊里放 4 个标签，右侧独立圆形搜索按钮。
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onSearch,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onSearch;

  static const items = [
    (Sf.home, '首页'),
    (Sf.explore, '发现'),
    (Sf.library, '媒体库'),
    (Sf.settings, '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  height: kBottomBarHeight,
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF1C1C1E).withValues(alpha: 0.78)
                        : Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: dark ? const Color(0x1FFFFFFF) : const Color(0x12000000),
                      width: 0.6,
                    ),
                  ),
                  child: Row(
                    children: List.generate(items.length, (i) {
                      final selected = i == index;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(i),
                          child: Center(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: selected ? 1 : 0.62,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(items[i].$1, size: 22, color: selected ? Accent.color.value : AppColors.label(context)),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].$2,
                                    style: AppType.caption2.copyWith(
                                      fontSize: 10,
                                      color: selected ? Accent.color.value : AppColors.secondaryLabel(context),
                                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: onSearch,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                width: kBottomBarHeight,
                height: kBottomBarHeight,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark
                      ? const Color(0xFF1C1C1E).withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.8),
                  border: Border.all(color: dark ? const Color(0x1FFFFFFF) : const Color(0x12000000), width: 0.6),
                ),
                child: Icon(Sf.search, size: 24, color: AppColors.label(context)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 迷你播放器（悬浮胶囊，在 tab 栏上方）
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PlayerEngine.instance,
      builder: (context, _) {
        final e = PlayerEngine.instance;
        final track = e.current;
        if (track == null) return const SizedBox.shrink();
        final dark = Theme.of(context).brightness == Brightness.dark;
        return GestureDetector(
          onTap: onTap ?? () => openPlayer(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kMiniPlayerHeight / 2),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Container(
                height: kMiniPlayerHeight,
                padding: const EdgeInsets.fromLTRB(4, 0, 6, 0),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF2C2C2E).withValues(alpha: 0.82)
                      : Colors.white.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(kMiniPlayerHeight / 2),
                  border: Border.all(color: dark ? const Color(0x1FFFFFFF) : const Color(0x12000000), width: 0.6),
                ),
                child: Row(
                  children: [
                    Cover(NetEaseCover.of(track), size: 36, radius: 6),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track['name'] as String? ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.footnote.copyWith(fontWeight: FontWeight.w600, color: AppColors.label(context), fontSize: 13.5),
                          ),
                          Text(
                            track['artist'] as String? ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.caption.copyWith(color: AppColors.secondaryLabel(context), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: e.togglePlay,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: e.resolving
                            ? const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                            : Icon(e.isPlaying ? Sf.pause : Sf.play, size: 20, color: AppColors.label(context)),
                      ),
                    ),
                    GestureDetector(
                      onTap: e.next,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(Sf.forward, size: 24, color: AppColors.label(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 从歌曲 map 里取封面
class NetEaseCover {
  static String of(Map<String, dynamic> t) => (t['cover'] as String?) ?? '';
}
