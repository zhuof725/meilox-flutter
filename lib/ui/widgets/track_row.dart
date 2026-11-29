import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' show GlobalKey;

import '../../data/api.dart';
import '../../data/player.dart';
import '../icons.dart';
import '../theme.dart';
import 'common.dart';

/// 歌曲行（原项目 TrackItem / GroupedSongRow）：
/// 左侧星标 + 封面 + 标题/艺人 + ……；正在播放时标题变强调色并显示跳动条。
class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    this.onTap,
    this.onMore,
    this.showIndex,
    this.showStar = true,
    this.trailing,
    this.showWaveWhenPlaying = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
    this.coverSize = 44,
    this.forAlbum = false,
  });

  final Map<String, dynamic> track;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final int? showIndex;
  final bool showStar;
  final Widget? trailing;
  final bool showWaveWhenPlaying;
  final EdgeInsets padding;
  final double coverSize;

  /// 专辑页不显示封面，只显示序号（Apple Music 风格）
  final bool forAlbum;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: Accent.color,
      builder: (context, accent, _) => AnimatedBuilder(
        animation: PlayerEngine.instance,
        builder: (context, _) {
          final engine = PlayerEngine.instance;
          final playing = engine.currentId == track['id'];
          final liked = engine.isLiked(track['id'] as int?);
          final titleColor = playing ? accent : AppColors.label(context);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: padding,
              child: Row(
                children: [
                  if (showStar)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Icon(liked ? Sf.starFilled : Sf.star, size: 15, color: liked ? accent : AppColors.secondaryLabel(context).withValues(alpha: 0.7)),
                    ),
                  if (showWaveWhenPlaying && playing)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Icon(Sf.bars, size: 16, color: accent),
                    ),
                  if (!forAlbum)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Cover(coverFrom2(track), size: coverSize, radius: 6),
                    ),
                  if (showIndex != null)
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${showIndex! + 1}',
                        style: AppType.body.copyWith(color: AppColors.secondaryLabel(context)),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track['name'] as String? ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.callout.copyWith(color: titleColor),
                        ),
                        if (forAlbum && (track['artist'] as String? ?? '').isNotEmpty)
                          Text(
                            track['artist'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context)),
                          )
                        else
                          Text(
                            track['artist'] as String? ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context)),
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null) trailing!,
                  if (onMore != null)
                    GestureDetector(
                      onTap: onMore,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(Sf.more, size: 20, color: AppColors.secondaryLabel(context)),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

String coverFrom2(Map<String, dynamic> t) => NeteaseApi.coverFrom(t['cover'], size: 120);

/// 三首歌曲小列表（首页「专属你的『电子』精选」这种）
class TrackListBlock extends StatelessWidget {
  const TrackListBlock({super.key, required this.tracks, this.onPlay, this.onMore});

  final List<Map<String, dynamic>> tracks;
  final void Function(int index)? onPlay;
  final void Function(int index)? onMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(tracks.length, (i) {
        return TrackRow(
          track: tracks[i],
          onTap: () => onPlay?.call(i),
          onMore: () => onMore?.call(i),
        );
      }),
    );
  }
}

/// 歌单/专辑卡片（首页「推荐歌单」横向滑动）
class PlaylistCard extends StatelessWidget {
  const PlaylistCard({super.key, required this.item, this.onTap, this.width = 160});

  final Map<String, dynamic> item;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final name = item['name'] as String? ?? '';
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Cover(NeteaseApi.coverFrom(item['cover'], size: 400), size: width, radius: 8),
                if (item['playCount'] != null && (item['playCount'] as num) > 0)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow_rounded, size: 12, color: Colors.white),
                          const SizedBox(width: -2),
                          Text(
                            formatCount(item['playCount'] as num),
                            style: AppType.caption2.copyWith(color: Colors.white, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.footnote.copyWith(color: AppColors.label(context), height: 1.25),
            ),
            if (item['copywriter'] != null && (item['copywriter'] as String).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  item['copywriter'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.caption.copyWith(color: AppColors.secondaryLabel(context)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
